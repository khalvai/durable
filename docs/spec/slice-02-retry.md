# Slice 2 — Retry and Backoff

> **Status:** `planned` — no properties are stated yet.
>
> **Depends on:** [Slice 1](./slice-01-step-lifecycle.md).
>
> **Vocabulary:** [`../GLOSSARY.md`](../GLOSSARY.md).

## Scope

Retryable vs. permanent failures; `scheduleRetry`; `computeBackoffDelay`;
`maxAttempts`; `next_attempt_at`; `RetryableError`, `PermanentError`, and
`StepTimeoutError`.

## Not yet claimed

No invariants or liveness properties are stated for this slice yet.

## Open questions

- Does `maxAttempts` count claims or failures?
- Does a lease expiry consume an attempt? (Interacts with Slice 3.)
- Is the backoff delay a pure function of `attempts`, and what is the fairness
  assumption for retries?
- Which event marks a retry (`step.retry_scheduled`), and what does it record?

## Out of scope

Leases and recovery (Slice 3); compensation (Slice 4).
