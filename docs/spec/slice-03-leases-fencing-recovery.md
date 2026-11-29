# Slice 3 — Leases, Fencing, Recovery

> **Status:** `planned` — no properties are stated yet.
>
> **Depends on:** [Slice 1](./slice-01-step-lifecycle.md),
> [Slice 2](./slice-02-retry.md).
>
> **Vocabulary:** [`../GLOSSARY.md`](../GLOSSARY.md).

## Scope

Lease acquisition and expiry; `recoverExpiredLeases`; conditional completion
updates; stale results; cancelled runs; at most one running attempt.

## Not yet claimed

No invariants or liveness properties are stated for this slice yet.

## Open questions

- What is the lease duration assumption, and what clock model does it need?
- Can a worker finish after its lease expired? What happens to its result?
- What does "at most one running attempt" mean across processes?
- When does recovery retry a step, and when does it fail it?
- How does a cancelled run interact with an in-flight step?

## Out of scope

Compensation (Slice 4); downstream effects (Slice 5).
