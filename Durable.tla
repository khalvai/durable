------------------------------ MODULE Durable ------------------------------
(***************************************************************************)
(* Model of a Temporal-style durable workflow engine.                      *)
(*                                                                         *)
(* Modelled: event history per workflow, workflow-task queue with leases,  *)
(* optimistic-concurrency commits, worker crashes, lease expiry (stale     *)
(* workers), activity queue with bounded retries and duplicate/stale       *)
(* completion reports.                                                     *)
(*                                                                         *)
(* The workflow program is fixed and deterministic:                        *)
(*    for i in 1..Steps: execute activity i; then complete the workflow.   *)
(* A failed activity (retries exhausted) fails the workflow.               *)
(***************************************************************************)
EXTENDS Naturals, Sequences, FiniteSets

CONSTANTS
    Workers,        \* set of workflow workers
    Workflows,      \* set of workflow ids
    Steps,          \* number of sequential activities in the program
    MaxAttempts,    \* activity retry bound (S7)
    MaxCrashes,     \* environment budget: worker crashes (needed for liveness)
    VersionCheck    \* TRUE = commit needs history version match (the design under test)

VARIABLES
    history,   \* history[wf] : sequence of events (the event store)
    wfTask,    \* wfTask[wf]  : "none" | "queued" | "leased"   (server side)
    wk,        \* wk[w]       : Idle | [wf, ver]  (worker-local snapshot of a leased task)
    act,       \* act[wf][i]  : [status, attempts]  (activity task state)
    crashes    \* number of crashes so far

vars == <<history, wfTask, wk, act, crashes>>

(***************************************************************************)
(* Events and the pure decision function (the replayed workflow code)      *)
(***************************************************************************)
EventTypes == {"Started", "ActScheduled", "ActCompleted", "ActFailed",
               "WfCompleted", "WfFailed", "None"}
Ev(t, i) == [type |-> t, id |-> i]
NoCmd    == Ev("None", 0)
Idle     == [wf |-> "none", ver |-> 0]   \* worker holds no task
Event    == [type : EventTypes, id : 0..Steps]

Count(h, t) == Cardinality({i \in 1..Len(h) : h[i].type = t})
HasEv(h, t, id) == \E i \in 1..Len(h) : h[i].type = t /\ h[i].id = id
IsTerminal(h) == \E i \in 1..Len(h) : h[i].type \in {"WfCompleted", "WfFailed"}

\* Deterministic: depends ONLY on the history prefix (no clock, no randomness).
Decide(h) ==
    IF IsTerminal(h) THEN NoCmd
    ELSE IF Count(h, "ActFailed") > 0 THEN Ev("WfFailed", 0)
    ELSE LET n == Count(h, "ActCompleted")
         IN  IF Count(h, "ActScheduled") > n THEN NoCmd          \* waiting for activity
             ELSE IF n < Steps THEN Ev("ActScheduled", n + 1)
             ELSE Ev("WfCompleted", 0)

(***************************************************************************)
(* Initial state: every workflow started, first workflow task queued       *)
(***************************************************************************)
Init ==
    /\ history = [wf \in Workflows |-> <<Ev("Started", 0)>>]
    /\ wfTask  = [wf \in Workflows |-> "queued"]
    /\ wk      = [w \in Workers |-> Idle]
    /\ act     = [wf \in Workflows |->
                    [i \in 1..Steps |-> [status |-> "none", attempts |-> 0]]]
    /\ crashes = 0

(***************************************************************************)
(* Helper: server appends an externally caused event and wakes the workflow *)
(***************************************************************************)
AppendExternal(wf, e) ==
    /\ ~IsTerminal(history[wf])
    /\ history' = [history EXCEPT ![wf] = Append(@, e)]
    /\ wfTask'  = [wfTask EXCEPT ![wf] = IF @ = "none" THEN "queued" ELSE @]

(***************************************************************************)
(* Workflow-task actions                                                   *)
(***************************************************************************)
\* A worker leases the task and snapshots the history version it sees.
WfPoll(w, wf) ==
    /\ wk[w] = Idle
    /\ wfTask[wf] = "queued"
    /\ wfTask' = [wfTask EXCEPT ![wf] = "leased"]
    /\ wk'     = [wk EXCEPT ![w] = [wf |-> wf, ver |-> Len(history[wf])]]
    /\ UNCHANGED <<history, act, crashes>>

\* The worker replays its snapshot, produces a command, and tries to commit it.
WfCommit(w) ==
    /\ wk[w] # Idle
    /\ LET r   == wk[w]
           wf  == r.wf
           h   == history[wf]
           cmd == Decide(SubSeq(h, 1, r.ver))
           ok  == (~VersionCheck) \/ Len(h) = r.ver     \* optimistic concurrency
       IN /\ wk' = [wk EXCEPT ![w] = Idle]
          /\ IF ok
             THEN /\ IF cmd.type = "None"
                     THEN UNCHANGED history
                     ELSE history' = [history EXCEPT ![wf] = Append(@, cmd)]
                  /\ wfTask' = [wfTask EXCEPT ![wf] = "none"]
                  /\ act' = IF cmd.type = "ActScheduled"
                              THEN [act EXCEPT ![wf][cmd.id] =
                                        [status |-> "queued", attempts |-> 0]]
                              ELSE act
             ELSE \* rejected: history moved on; ask for a fresh task
                  /\ UNCHANGED <<history, act>>
                  /\ wfTask' = [wfTask EXCEPT ![wf] = IF IsTerminal(h) THEN "none" ELSE "queued"]
    /\ UNCHANGED crashes

\* Lease timeout: the task becomes dispatchable again; the old worker may still be alive.
WfLeaseExpire(wf) ==
    /\ wfTask[wf] = "leased"
    /\ wfTask' = [wfTask EXCEPT ![wf] = "queued"]
    /\ UNCHANGED <<history, wk, act, crashes>>

\* Worker dies and forgets its snapshot (lease expiry will recover the task).
WorkerCrash(w) ==
    /\ wk[w] # Idle
    /\ crashes < MaxCrashes
    /\ wk' = [wk EXCEPT ![w] = Idle]
    /\ crashes' = crashes + 1
    /\ UNCHANGED <<history, wfTask, act>>

(***************************************************************************)
(* Activity actions (at-least-once execution)                              *)
(***************************************************************************)
ActStart(wf, i) ==
    /\ act[wf][i].status = "queued"
    /\ act' = [act EXCEPT ![wf][i] =
                  [status |-> "running", attempts |-> act[wf][i].attempts + 1]]
    /\ UNCHANGED <<history, wfTask, wk, crashes>>

\* Success report. Also accepted from a stale attempt (status "queued" after a
\* timeout/requeue); the server records exactly one completion per activity.
ActComplete(wf, i) ==
    /\ act[wf][i].status \in {"running", "queued"}
    /\ act[wf][i].attempts >= 1
    /\ act' = [act EXCEPT ![wf][i] =
                  [status |-> "done", attempts |-> act[wf][i].attempts]]
    /\ AppendExternal(wf, Ev("ActCompleted", i))
    /\ UNCHANGED <<wk, crashes>>

\* Failure or timeout of an attempt: retry if budget remains, else fail terminally.
ActFailAttempt(wf, i) ==
    /\ act[wf][i].status = "running"
    /\ IF act[wf][i].attempts < MaxAttempts
       THEN /\ act' = [act EXCEPT ![wf][i] =
                          [status |-> "queued", attempts |-> act[wf][i].attempts]]
            /\ UNCHANGED <<history, wfTask>>
       ELSE /\ act' = [act EXCEPT ![wf][i] =
                          [status |-> "failed", attempts |-> act[wf][i].attempts]]
            /\ AppendExternal(wf, Ev("ActFailed", i))
    /\ UNCHANGED <<wk, crashes>>

AllDone == \A wf \in Workflows : IsTerminal(history[wf])
Done    == AllDone /\ UNCHANGED vars      \* terminal stuttering (not a deadlock)

Next ==
    \/ \E w \in Workers, wf \in Workflows : WfPoll(w, wf)
    \/ \E w \in Workers : WfCommit(w) \/ WorkerCrash(w)
    \/ \E wf \in Workflows : WfLeaseExpire(wf)
    \/ \E wf \in Workflows, i \in 1..Steps :
          ActStart(wf, i) \/ ActComplete(wf, i) \/ ActFailAttempt(wf, i)
    \/ Done

Fairness ==
    /\ \A wf \in Workflows : WF_vars(\E w \in Workers : WfPoll(w, wf))
    /\ \A w \in Workers : WF_vars(WfCommit(w))
    /\ \A wf \in Workflows : WF_vars(WfLeaseExpire(wf))
    /\ \A wf \in Workflows, i \in 1..Steps :
          /\ WF_vars(ActStart(wf, i))
          /\ WF_vars(ActComplete(wf, i) \/ ActFailAttempt(wf, i))

Spec == Init /\ [][Next]_vars /\ Fairness

(***************************************************************************)
(* CORRECTNESS PROPERTIES                                                  *)
(***************************************************************************)
TypeOK ==
    /\ \A wf \in Workflows : history[wf] \in Seq(Event)
    /\ \A wf \in Workflows : wfTask[wf] \in {"none", "queued", "leased"}
    /\ \A w \in Workers : wk[w] = Idle \/ (wk[w].wf \in Workflows /\ wk[w].ver \in Nat)
    /\ crashes \in 0..MaxCrashes

\* S1/S4/S5: structure of every history
WellFormed(h) ==
    /\ Len(h) >= 1 /\ h[1].type = "Started"
    /\ \A i \in 2..Len(h) : h[i].type # "Started"
    /\ \A i \in 1..Len(h) : h[i].type \in {"WfCompleted", "WfFailed"} => i = Len(h)
    /\ \A i \in 1..Len(h) : h[i].type \in {"ActCompleted", "ActFailed"} =>
          \E j \in 1..(i-1) : h[j].type = "ActScheduled" /\ h[j].id = h[i].id
    /\ \A i, j \in 1..Len(h) :
          (i # j /\ h[i].type = h[j].type /\ h[i].type \in {"ActScheduled", "ActCompleted"})
              => h[i].id # h[j].id
    /\ \A i, j \in 1..Len(h) :
          (h[i].type = "ActCompleted" /\ h[j].type = "ActFailed") => h[i].id # h[j].id
S_WellFormed == \A wf \in Workflows : WellFormed(history[wf])

\* S2/S3: replay equivalence. Every workflow-originated event is exactly what
\* re-running the program over the preceding prefix produces.
S_ReplayConsistent ==
    \A wf \in Workflows :
        LET h == history[wf]
        IN \A i \in 1..(Len(h) - 1) :
              h[i+1].type \in {"ActScheduled", "WfCompleted", "WfFailed"}
                  => h[i+1] = Decide(SubSeq(h, 1, i))

\* S6/S7: activity bookkeeping agrees with history; retry bound holds
S_ActivityAgree ==
    \A wf \in Workflows, i \in 1..Steps :
        /\ act[wf][i].attempts <= MaxAttempts
        /\ (act[wf][i].status = "done")   <=> HasEv(history[wf], "ActCompleted", i)
        /\ (act[wf][i].status = "failed") <=> HasEv(history[wf], "ActFailed", i)

\* S1: history is append-only. S5: terminal workflows never change.
AppendOnly ==
    [][\A wf \in Workflows :
         /\ Len(history'[wf]) >= Len(history[wf])
         /\ SubSeq(history'[wf], 1, Len(history[wf])) = history[wf]]_vars
TerminalFinal ==
    [][\A wf \in Workflows : IsTerminal(history[wf]) => history'[wf] = history[wf]]_vars

\* L1-L4 (under fairness, finite crashes): every workflow reaches a terminal state
Liveness == \A wf \in Workflows : <>(IsTerminal(history[wf]))

=============================================================================
