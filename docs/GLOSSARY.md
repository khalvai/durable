# Glossary — Shared Vocabulary

This document defines the words used in the Durable Workflow Engine. The same
words are used in the code, the specification, the tests, and the presentation.

> **Rule:** one word, one meaning. If the code and this document disagree, one of
> them is wrong. Fix it in the same change.

This document is written in plain English. It does not use design-school terms
such as "ubiquitous language," "aggregate root," or "unit of work." Those words
are not in the code, and using them would add assumptions the project does not
make. Section 6 lists them, with the plain words used instead.

---

## How to use this document

1. **One word, one meaning.** Do not use a term as a synonym for another.
2. **Prefer the code name.** If you mean `Attempt`, write `Attempt`, not "try."
3. **No silent synonyms.** If a new word is needed, add it here first.
4. **Say which level you mean.** This system has three levels (below). A sentence
   like "the step failed" is ambiguous until you say which level.

---

## The three levels

The code has three levels. They are not interchangeable.

| Level | Object | What it is the unit of |
| --- | --- | --- |
| Business | **Run** | one order, one outcome |
| Execution | **Step** | one piece of work: claim, execute, retry, compensate |
| Record | **Transition** (event + attempt) | one durable fact |

What the code shows:

- `steps.run_id` references `runs.id`.
- `attempts.step_id` references `steps.id`.
- Each state change runs in one database transaction.
- The `events` table is append-only and ordered by `seq`.

Which level is "the centre" depends on the question:

- For **business meaning**, the centre is the **Run**.
- For **execution**, the centre is the **Step**.
- For **verification**, the centre is the **transition**.

The rest of this document says which level it means.

---

## 0. Four words people confuse

| Word | Meaning | Code |
| --- | --- | --- |
| **Workflow** | The *template*: a named, ordered list of step definitions | `WorkflowDefinition` |
| **Run** | One *instance* of a workflow, with input and an outcome | `Run` |
| **Step** | One piece of work *inside a run* | `Step` |
| **Attempt** | One *try* at executing or compensating a step | `Attempt` |

Rule of thumb:

> **Workflow** is a noun you *register*. **Run** is a noun you *create*.
> **Step** is a noun you *claim*. **Attempt** is a noun you *record*.

---

## 1. Template terms

The template is static. It is registered at boot and does not change while a run
is in flight.

| Word | Meaning | Code |
| --- | --- | --- |
| **Workflow Definition** | A registered template: `name`, optional `version`, ordered `steps`, optional `defaultRetry`. | `WorkflowDefinition` (`src/domain/types.ts`) |
| **Step Definition** | The template for one piece of work: `name`, `execute`, optional `compensate`, optional `retry`, optional `timeoutMs`. | `StepDefinition` (`src/domain/types.ts`) |
| **Registry** | The in-memory map of workflow definitions, keyed by name, filled at boot. | `WorkflowRegistry` (`src/engine/registry.ts`) |
| **Retry Policy** | `maxAttempts`, `initialDelayMs`, `maxDelayMs`, `backoffFactor`. Chosen at run creation and stored on each step. | `RetryPolicy` (`src/domain/types.ts`) |
| **Compensation Definition** | The optional undo function attached to a step definition. | `StepDefinition.compensate` |
| **Step Order** | The position of a step in the definition. It is the only ordering authority. | `StepDefinition[]` index → `Step.index` |

**Retry policy resolution order** (later wins):

```
DEFAULT_RETRY_POLICY  →  workflow.defaultRetry  →  step.retry
```

Resolved by `resolveRetryPolicy()` in `src/engine/registry.ts`.

---

## 2. Run-time terms

These objects exist when a run is created. They are what the engine handles.

| Word | Meaning | Code |
| --- | --- | --- |
| **Run** | One instance of a workflow: status, input, output, error, idempotency key, timestamps. | `Run` (`src/domain/types.ts`) |
| **Step** | One piece of work inside a run, identified by `(runId, index)`. It carries status, attempts, retry snapshot, idempotency key, output, and error. | `Step` (`src/domain/types.ts`) |
| **Attempt** | One execution or compensation try of a step: `kind`, `attemptNumber`, `workerId`, status, error, timestamps. | `Attempt` (`src/domain/types.ts`) |
| **Lease** | Temporary ownership of a step by a worker, with an expiry time. Stored as `lease_owner` + `lease_expires_at` on the `steps` row; not exposed on `Step`. | `steps.lease_owner`, `steps.lease_expires_at` (`src/db/database.ts`) |
| **Worker** | A process that polls for, claims, and executes steps. Identified by `workerId`. | `WorkflowEngine`, `workerId` (`src/engine/engine.ts`) |
| **Engine** | The execution loop: recover leases, claim due steps, execute, save the outcome. | `WorkflowEngine` (`src/engine/engine.ts`) |
| **Claim** | To take a step for execution: set `running`, set the lease, increment `attempts`, insert an `Attempt`. | `RunStore.claimNext()` (`src/engine/store.ts`) |
| **Fencing** | Rejecting a result from a worker that no longer owns the step, by checking `lease_owner` and `attempts` in the update. | `markStepSucceeded()` / `failStep()` guards (`src/engine/store.ts`) |
| **Idempotency Key** | A stable key for a step's side effect. It is passed to downstream services so a retry does not repeat the effect. | `StepContext.idempotencyKey` |
| **Output** | The value produced by a successful step or run. Saved as JSON. | `Step.output`, `Run.output` |
| **Error** | A saved failure: `name`, `message`, optional `code`, optional `details`. | `SerializedError` (`src/domain/types.ts`) |

**Idempotency key format:**

```
execute:    <runId>:<index>:<stepName>
compensate: <runId>:<index>:<stepName>:compensate
```

**Attempt numbering:** starts at 1 and has no gaps per `(step, kind)`.
`attempts` counts execution attempts; `compensationAttempts` counts compensation
attempts.

---

## 3. Coordination terms

| Word | Meaning | Code |
| --- | --- | --- |
| **Compensating Sequence** | Undoing already-completed steps, in reverse order, after a permanent failure. Also called a *saga*. | `beginCompensation()` (`src/engine/store.ts`) |
| **Compensation** | The run-time execution of a step's `compensate` function. | `claimCompensation()` / `markCompensated()` |
| **Retry** | Running a failed step again after a delay, while attempts remain. | `scheduleRetry()` (`src/engine/store.ts`) |
| **Backoff** | The delay before the next retry: `initialDelayMs × backoffFactor^(failedAttempt−1)`, capped at `maxDelayMs`. | `computeBackoffDelay()` (`src/engine/registry.ts`) |
| **Recovery** | Reclaiming steps whose lease expired after a crash, then retrying or failing them. | `recoverExpiredLeases()` (`src/engine/store.ts`) |
| **Cancellation** | Stopping future steps of a `pending`/`running` run. **It is not a rollback.** | `cancelRun()` (`src/engine/store.ts`) |
| **Skip** | Marking a step as not-to-run: a later step after a failure, or a pending step after cancellation. | `StepStatus = "skipped"` |
| **Retryable Failure** | A failure that may succeed on another attempt. | `RetryableError`, timeouts (`src/engine/errors.ts`) |
| **Permanent Failure** | A failure that will not succeed on retry; it starts compensation. | `PermanentError` (`src/engine/errors.ts`) |

**Failure classification:** `RetryableError`, `StepTimeoutError`, and unknown
errors are retryable. `PermanentError` skips straight to compensation.

---

## 4. Evidence and verification terms

| Word | Meaning | Code |
| --- | --- | --- |
| **Event** | An append-only record of one transition, ordered by `seq`. | `WorkflowEvent` (`src/domain/types.ts`) |
| **Trace** | The recorded history of a run: its events and attempts in order. **This is what you check.** | `events` + `attempts` tables |
| **Invariant** | A condition that must always be true in every reachable state. | see `docs/spec/` |
| **Safety** | "Nothing bad happens." A safety property is an invariant. | see `docs/spec/` |
| **Liveness** | "Something good eventually happens." A progress property. | see `docs/spec/` |
| **Specification** | The invariants, liveness properties, and assumptions the system must satisfy. | `docs/spec/` |
| **Oracle** | The check that decides whether a behaviour is correct or incorrect. | tests, invariant checker, trace checker |
| **Mutation** | A deliberate change to the code, used to test whether the oracle notices. | mutation testing |
| **Fault Model** | The assumptions about what can fail: crashes, timing, storage, downstream services. | `docs/spec/` |

### Event vocabulary

Events are the words of the trace. The engine writes:

```
run.created                 run.started
step.started                step.succeeded
run.completed               step.retry_scheduled
step.failed                 run.compensating
step.compensation_scheduled run.compensated
step.compensation_started   step.compensated
step.compensation_retry_scheduled
step.compensation_failed    step.skipped
step.lease_expired          run.cancelled
run.failed
```

Every state change in the store should have exactly one matching event. That is
the trace-completeness property.

---

## 5. The three status vocabularies

The word **status** is the most overloaded word in the project. There are three
different state machines. Never mix them.

### RunStatus

`pending · running · completed · failed · compensating · compensated · cancelled`

| State | Meaning |
| --- | --- |
| `pending` | Created; no step has been claimed yet. |
| `running` | At least one step has been claimed. |
| `completed` | All steps succeeded; the run has an output. |
| `compensating` | A step failed permanently; completed steps are being undone. |
| `compensated` | All required compensations succeeded. |
| `failed` | A compensation failed; manual action may be needed. |
| `cancelled` | Cancelled before completion; no rollback was performed. |

### StepStatus

`pending · running · succeeded · failed · skipped · pending_compensation · compensating · compensated · compensation_failed`

| State | Meaning |
| --- | --- |
| `pending` | Ready to run once its predecessor succeeded and `next_attempt_at` is due. |
| `running` | Claimed by a worker and inside a lease. |
| `succeeded` | `execute` returned; the output is saved. |
| `failed` | Execution used all its attempts, or hit a permanent failure. |
| `skipped` | Will not run: a later step after a failure, or a pending step after cancel. |
| `pending_compensation` | Scheduled to be undone, waiting for a claim. |
| `compensating` | `compensate` is running inside a lease. |
| `compensated` | `compensate` succeeded. |
| `compensation_failed` | `compensate` used all its attempts; the run becomes `failed`. |

### AttemptStatus

`running · succeeded · failed · lease_expired · superseded`

| State | Meaning |
| --- | --- |
| `running` | The attempt is in progress. |
| `succeeded` | The attempt finished and its result was saved. |
| `failed` | The attempt threw and its failure was saved. |
| `lease_expired` | The worker died or stalled; recovery took the step back. |
| `superseded` | A newer worker took over; this attempt's result was thrown away. |

### AttemptKind

`execute · compensate` — which kind of attempt this is.

---

## 6. Words to avoid

These words are ambiguous here. Do not use them unless you first add a precise
definition to this document.

| Word | Why it is avoided | Use instead |
| --- | --- | --- |
| **plan** | Suggests a fixed sequence. Also overloaded in AI agents (planning vs. execution). | `Workflow Definition`, `Step Order` |
| **task** | Could mean a step, a run, or an outside job. | `Step` or `Run` |
| **job** | Same ambiguity; often means a queue item. | `Step` or `Run` |
| **process** | Could mean the OS process, the workflow, or the business process. | `Run`, `Worker`, or `Workflow` |
| **activity** | A term from other engines; not used here. | `Step` |
| **transaction** | Could mean a database transaction or a business transaction. | `Database Transaction` or `Run` |
| **done** | Ambiguous: succeeded, completed, or compensated? | `succeeded` / `completed` / `compensated` |
| **ubiquitous language** | A design-school term. It names the purpose of this document but is not in the code. | `Shared Vocabulary` |
| **aggregate / aggregate root** | A design-school term. It suggests one consistency boundary, but this system commits one transition at a time. | `Run` (the top-level record) |
| **unit of work** | A design-school term. It names a different pattern (tracking changes in a transaction). | `Step` (the piece of work) |
| **nexus** | A borrowed word that adds no information. | `the centre` / `the central concept` |

---

## 7. Word → code map

| Word | Primary symbol | File |
| --- | --- | --- |
| Workflow Definition | `WorkflowDefinition` | `src/domain/types.ts` |
| Step Definition | `StepDefinition` | `src/domain/types.ts` |
| Run | `Run`, `RunStatus` | `src/domain/types.ts` |
| Step | `Step`, `StepStatus` | `src/domain/types.ts` |
| Attempt | `Attempt`, `AttemptStatus`, `AttemptKind` | `src/domain/types.ts` |
| Retry Policy | `RetryPolicy`, `resolveRetryPolicy` | `src/domain/types.ts`, `src/engine/registry.ts` |
| Registry | `WorkflowRegistry` | `src/engine/registry.ts` |
| Engine | `WorkflowEngine` | `src/engine/engine.ts` |
| Claim / Fencing / Recovery | `RunStore` | `src/engine/store.ts` |
| Event | `WorkflowEvent` | `src/domain/types.ts` |
| Store | `RunStore` | `src/engine/store.ts` |
| Schema | `SCHEMA`, `Database` | `src/db/database.ts` |
| Service | `WorkflowService` | `src/engine/workflow-service.ts` |
| Errors | `RetryableError`, `PermanentError`, `StepTimeoutError` | `src/engine/errors.ts` |

---

## 8. Maintenance

- Add a word **before** you use it in code, tests, or slides.
- Every word must name its code symbol.
- When a symbol is renamed, update this document in the same commit.
- Keep the three status vocabularies separate. If a sentence needs "status,"
  write which one: `RunStatus`, `StepStatus`, or `AttemptStatus`.
- This document is the source of truth for naming. The specification
  (`docs/spec/`) is written in these words; the tests are evidence for it.
