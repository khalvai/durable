# Slice 4 — Compensation

> **Status:** `planned` — no properties are stated yet.
>
> **Depends on:** [Slice 1](./slice-01-step-lifecycle.md),
> [Slice 2](./slice-02-retry.md).
>
> **Vocabulary:** [`../GLOSSARY.md`](../GLOSSARY.md).

## Scope

`beginCompensation`; the `pending_compensation`, `compensating`, `compensated`,
`compensation_failed`, and `skipped` states; reverse order; eligibility;
compensation retry.

## Not yet claimed

No invariants or liveness properties are stated for this slice yet.

## Open questions

- Which steps are eligible for compensation? (Only `succeeded` steps before the
  failed step.)
- What exactly does "reverse order" guarantee?
- What happens when a compensation fails permanently? (Run becomes `failed`;
  later compensations are `skipped`.)
- Is compensation repeat-safe through the `:compensate` idempotency key?
- Does this slice relax Slice 1's S6 (`succeeded` is terminal)? If so, record it
  in both files.

## Out of scope

Downstream effects and their observation (Slice 5).
