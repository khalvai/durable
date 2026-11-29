# Specification — Index

This folder holds the specification of the Durable Workflow Engine, **one file
per slice**. The vocabulary is global and lives in
[`../GLOSSARY.md`](../GLOSSARY.md). The specification is sliced so each part can
be written, reviewed, and checked on its own.

> **Status:** Slice 1 is `specified`. Slices 2–6 are `planned` and make no
> claims yet.

## File naming pattern

```
docs/spec/slice-NN-<kebab-name>.md
```

- `NN` — two digits, in dependency order (`01`, `02`, …).
- `<kebab-name>` — lowercase words separated by hyphens.
- Example: `slice-01-step-lifecycle.md`.
- Tests mirror the spec: `tests/spec/slice-NN-<kebab-name>.test.ts`.

## Slice template

Every slice file contains, in this order:

1. **Status** — one of the values below.
2. **Scope** — what the slice covers.
3. **Depends on** — earlier slices it builds on.
4. **State machines** — only the transitions in this slice.
5. **Property register** — the rows for this slice.
6. **Invariants** — each with statement, why, code, and oracle.
7. **Liveness** — if any.
8. **Assumptions** — the fault model for this slice.
9. **Correctness statement** — the sentence the slice is judged against.
10. **Traceability** — property → code → oracle → status.
11. **Out of scope** — what the slice does not claim.
12. **Open questions** — what must be decided before the slice is complete.

## Status values

| Status | Meaning |
| --- | --- |
| `planned` | Scope only; no properties stated. |
| `specified` | Properties written; no oracle yet. |
| `checked` | An oracle exists and fails when the property is violated. |
| `mutation-tested` | A deliberate code change is known to be caught. |

## Property IDs

- `S` — safety invariant.
- `L` — liveness property.
- `E` — effect property.
- IDs are global across slices and never reused.

## Slice index

| Slice | File | Scope | Depends on | Status |
| --- | --- | --- | --- | --- |
| 1 | [`slice-01-step-lifecycle.md`](./slice-01-step-lifecycle.md) | claim → execute → save → complete, no faults | — | `specified` |
| 2 | [`slice-02-retry.md`](./slice-02-retry.md) | retry, backoff, failure classification | 1 | `planned` |
| 3 | [`slice-03-leases-fencing-recovery.md`](./slice-03-leases-fencing-recovery.md) | leases, fencing, crash recovery | 1, 2 | `planned` |
| 4 | [`slice-04-compensation.md`](./slice-04-compensation.md) | reverse-order undo after permanent failure | 1, 2 | `planned` |
| 5 | [`slice-05-effects-idempotency.md`](./slice-05-effects-idempotency.md) | at-most-once effects, idempotency | 4 | `planned` |
| 6 | [`slice-06-api-persistence.md`](./slice-06-api-persistence.md) | HTTP API, persistence across restart | 1–5 | `planned` |

## Property ID ranges

| Slice | IDs |
| --- | --- |
| 1 | S1–S8, L1–L2 |
| 2 | not assigned |
| 3 | not assigned |
| 4 | not assigned |
| 5 | not assigned |
| 6 | not assigned |

## Overall correctness statement

The engine is correct with respect to this specification if **every slice's
correctness statement holds under that slice's assumptions**, and the slices'
assumptions are compatible. Because later slices are not specified yet, this
statement is currently only as strong as Slice 1.

## Maintenance

- Add a slice file **before** adding properties to it.
- Keep the slice index and the property ID ranges in sync.
- When a later slice relaxes a property from an earlier slice, record the change
  in **both** files (as Slice 1 does for S6).
- Do not move a property to `checked` without an oracle that fails when the
  property is violated.
