# Slice 1 — Step Lifecycle (no faults)

> **Status:** `specified` — the properties are written; the oracles are not yet
> implemented. See the [specification index](./README.md) for the status values.
>
> **Depends on:** none.
>
> **Vocabulary:** [`../GLOSSARY.md`](../GLOSSARY.md).

## Scope

Slice 1 covers creating a run, claiming the first runnable step, executing it,
saving its result, advancing to the next step, and completing the run — with
**no faults**.

It does not cover retries, leases, crash recovery, fencing, compensation,
cancellation, timeouts, concurrent workers, downstream effects, or the HTTP API.
Those are later slices.

The slice is about two of the three levels:

| Level | Object | In Slice 1 |
| --- | --- | --- |
| Business | **Run** | Created, becomes `running`, becomes `completed` |
| Execution | **Step** | Claimed, executed, becomes `succeeded` |
| Record | **Transition** (event + attempt) | Each change is one event and one attempt row |

## State machines

Only the transitions shown are allowed in this slice. Anything else is a
violation of the slice's state machine.

```
Run:      pending ──claim step 0──► running ──last step succeeds──► completed

Step:     pending ──claim──► running ──execute returns────────────► succeeded

Attempt:  running ──execute returns───────────────────────────────► succeeded
```

Notes:

- A run is created as `pending`, with every step `pending`.
- Claiming step 0 moves the run to `running`.
- Each step is claimed only after its predecessor has `succeeded` (S1).
- When the last step succeeds, the run becomes `completed` (S2).
- In this slice, `succeeded` is terminal for a step. Slice 4 will later allow
  `succeeded → pending_compensation`; that is **not** part of this slice.

## Property register

| ID | Property (short) | Code | Oracle | Status |
| --- | --- | --- | --- | --- |
| S1 | Ordering: step *i* is claimed only if *i−1* succeeded | `claimNext` | ordering test + trace check | `specified` |
| S2 | Completion: a run is `completed` only if all steps succeeded | `markStepSucceeded` | happy-path test + trace check | `specified` |
| S3 | Claim atomicity: one claim → one attempt, `attempts + 1` | `claimForward` | claim test | `specified` |
| S4 | Attempt accounting: `attempts` equals execute-attempt rows | `claimForward`, `attempts` table | invariant-checker query | `specified` |
| S5 | Success persistence: status, output, attempt, event in one transaction | `markStepSucceeded` | persistence test | `specified` |
| S6 | No backward transition (slice-local) | status guards | post-completion test | `specified` |
| S7 | Run output equals the last step's output | `markStepSucceeded` | happy-path test | `specified` |
| S8 | Event completeness for the slice | `appendEvent` call sites | trace check | `specified` |
| L1 | Progress: a fault-free run reaches `completed` | `claimNext`, `markStepSucceeded` | `drain` test | `specified` |
| L2 | No starvation: every due, runnable step is eventually claimed | `claimNext` | multi-run test | `specified` |

## Invariants

Each invariant is stated for **every reachable state** of a run in Slice 1.

### S1 — Ordering

Let the steps of a run be indexed `0 … n−1`. A step with index `i > 0` is claimed
for execution only if the step with index `i−1` has status `succeeded` at the
moment of the claim.

Consequence in this slice: if step `i` is `running` or `succeeded`, then every
step `j < i` is `succeeded`.

- **Why it matters:** it prevents out-of-order side effects (for example,
  charging before reserving stock).
- **Code:** `claimNext` selects a forward step only when
  `s.step_index = 0 OR EXISTS (previous step with status = 'succeeded')`.
- **Oracle:** claim step 0, then assert `claimNext` does not return step 1 until
  step 0 is `succeeded`; and a trace check that no `step.started` for index `i`
  appears before `step.succeeded` for index `i−1`.

### S2 — Completion

A run is `completed` only if every step in the run has status `succeeded`. When
the last step (`index = n−1`) succeeds, the run becomes `completed` in the same
transaction.

This relies on S1 and on steps having contiguous indices (A4): by the time the
last step succeeds, every earlier step must already have succeeded.

- **Why it matters:** a completed run means the whole workflow finished, not just
  part of it.
- **Code:** `markStepSucceeded` counts the steps, checks `isLast`, and updates the
  run to `completed`.
- **Oracle:** happy-path test; trace check that `run.completed` appears only after
  every `step.succeeded`.

### S3 — Claim atomicity

Each successful claim of a step:

1. increments `attempts` by exactly 1,
2. sets the step to `running` with a lease,
3. inserts exactly one `Attempt` with `kind = 'execute'`,
   `attempt_number = attempts`, and status `running`.

A claim that loses the race changes zero rows and returns no task.

- **Why it matters:** one claim must correspond to exactly one attempt, or
  attempt accounting and recovery break.
- **Code:** `claimForward` uses a conditional
  `UPDATE … WHERE id = ? AND status = 'pending'`; if `changesOf(updated) === 0`
  it returns `null`; otherwise it inserts the attempt.
- **Oracle:** claim once; assert `step.attempts = 1`, exactly one execute attempt,
  and `attempt.attempt_number = 1`.

### S4 — Attempt accounting

For every step, `step.attempts` equals the number of `attempts` rows with
`kind = 'execute'` for that step. Execution attempt numbers are unique and lie in
`1 … step.attempts`.

- **Why it matters:** retry bounds, recovery, and fencing all read `attempts`.
- **Code:** `claimForward` sets `attempts = attempts + 1` and inserts the attempt
  with `attempt_number = row.attempts + 1`; the schema has
  `UNIQUE(step_id, kind, attempt_number)`.
- **Oracle:** invariant-checker query:
  `SELECT s.attempts, COUNT(a.id) … WHERE a.kind = 'execute' …` and assert equal.

### S5 — Success persistence

When a step succeeds, in **one transaction**:

1. the step becomes `succeeded` with its output saved,
2. the current attempt becomes `succeeded`,
3. `step.succeeded` is appended to the event log.

The step is **not** marked succeeded if its lease owner or attempt number no
longer matches.

- **Why it matters:** a crash between these writes would leave the record
  inconsistent; the transaction is what makes the transition atomic.
- **Code:** `markStepSucceeded` performs a conditional
  `UPDATE … WHERE id = ? AND status = 'running' AND lease_owner = ? AND attempts = ?`,
  then `finishAttempt`, then `appendEvent`.
- **Oracle:** execute a step, then read back the step status, output, attempt
  status, and event; assert all four agree.

### S6 — No backward transition (slice-local)

With no faults and no compensation, a step that reaches `succeeded` is never
claimed again, and a run that reaches `completed` never changes status.

- **Why it matters:** it is the baseline that later slices must preserve or
  explicitly relax.
- **Code:** `claimNext` only selects `status = 'pending'`; `markStepSucceeded`
  updates the run only `WHERE status IN ('pending', 'running')`.
- **Oracle:** after completion, assert `claimNext` returns `null` and the run
  status is still `completed`.
- **Scope note:** Slice 4 relaxes this for steps (`succeeded →
  pending_compensation`). The run-level part stays.

### S7 — Run output

On completion, `run.output` equals the output of the last step (`index = n−1`).

- **Why it matters:** the caller reads the run's output as the workflow result.
- **Code:** `markStepSucceeded` writes the last step's output to the run.
- **Oracle:** happy-path test; assert `run.output` equals the last step's output.

### S8 — Event completeness (slice-local)

For a successful run, the event log contains, in order:

```
run.created
run.started
step.started, step.succeeded        (index 0)
step.started, step.succeeded        (index 1)
…
run.completed
```

Every Slice 1 transition has exactly one corresponding event.

- **Why it matters:** the event log is the trace that later slices verify
  against. If a transition is missing from the trace, it cannot be checked.
- **Code:** `createRun`, `claimForward`, and `markStepSucceeded` call
  `appendEvent` once per transition.
- **Oracle:** trace check over `events` for a completed run.

## Liveness

Liveness is stated under a **fair scheduler**: the engine keeps polling, and no
step is ignored forever.

### L1 — Progress

If every handler returns successfully, every run created from a registered
workflow eventually reaches `completed`.

- **Bound:** at most `n` claims for a workflow with `n` steps, because each step
  succeeds on its first attempt.
- **Code:** `claimNext` returns the next due step; `markStepSucceeded` advances
  the run.
- **Oracle:** `drain` test with a finite workflow; assert `completed`.

### L2 — No starvation

Every step that is `pending`, whose predecessor is `succeeded`, and whose
`next_attempt_at` is due, is eventually claimed, provided the engine keeps
polling.

- **Code:** `claimNext` orders by `run.created_at`, then `step_index`; it returns
  one due step per call.
- **Oracle:** multi-run test; assert every run completes.

## Assumptions

The slice's claims are conditional on these assumptions. If an assumption is
false, the slice's guarantees do not apply.

| ID | Assumption |
| --- | --- |
| A1 | **No faults.** Handlers do not throw, do not hang, and the process does not crash. |
| A2 | **Handlers terminate.** Every `execute` returns a value in finite time. |
| A3 | **Single worker.** One engine polls the database. (The code also supports multiple workers; that is Slice 3.) |
| A4 | **Registered workflow.** The workflow is registered before the run is created, has at least one step, and step names are unique. |
| A5 | **Stable storage.** The database is not lost or corrupted during the run. |

## Correctness statement

> Under assumptions A1–A5, every run created from a registered workflow reaches
> `completed` after exactly `n` claims (one per step), and in every reachable
> state invariants S1–S8 hold.

This is the sentence the slice is judged against. It is deliberately narrow: it
does not claim anything about retries, crashes, or compensation.

## Traceability

| Property | Code location | Oracle to build | Status |
| --- | --- | --- | --- |
| S1 | `src/engine/store.ts` → `claimNext` | ordering test; trace check | `specified` |
| S2 | `src/engine/store.ts` → `markStepSucceeded` | happy-path test; trace check | `specified` |
| S3 | `src/engine/store.ts` → `claimForward` | claim test | `specified` |
| S4 | `src/engine/store.ts` → `claimForward`; `attempts` table | invariant-checker query | `specified` |
| S5 | `src/engine/store.ts` → `markStepSucceeded` | persistence test | `specified` |
| S6 | `src/engine/store.ts` → `claimNext`, `markStepSucceeded` | post-completion test | `specified` |
| S7 | `src/engine/store.ts` → `markStepSucceeded` | happy-path test | `specified` |
| S8 | `src/engine/store.ts` → `appendEvent` call sites | trace check | `specified` |
| L1 | `src/engine/store.ts` → `claimNext`; `markStepSucceeded` | `drain` test | `specified` |
| L2 | `src/engine/store.ts` → `claimNext` | multi-run test | `specified` |

Every row currently says `specified`. The next step is to turn these into
`checked` by writing the oracle, then into `mutation-tested` by deleting a line
and confirming the oracle notices.

## Out of scope

- Retry and backoff (Slice 2).
- Leases, fencing, and crash recovery (Slice 3).
- Compensation and reverse-order undo (Slice 4).
- Downstream effects and idempotency (Slice 5).
- Cancellation, timeouts, concurrent workers.
- HTTP API and persistence across process restart (Slice 6).

## Open questions

- Is `run.output` defined as the last step's output, or should it be a composed
  value? This slice states the current behaviour.
- Should a run with zero steps be allowed? The registry rejects empty workflows,
  so the slice assumes at least one step (A4).
- Is `step.started` emitted once per claim, or once per step? This slice states
  once per claim; in Slice 1 there is one claim per step.
- Should the run's `updated_at` change on every step success? The code updates it
  only on completion. This slice does not claim it.
