# Slice 5 — Effects and Idempotency

> **Status:** `planned` — no properties are stated yet.
>
> **Depends on:** [Slice 4](./slice-04-compensation.md).
>
> **Vocabulary:** [`../GLOSSARY.md`](../GLOSSARY.md).

## Scope

Idempotency keys; at-most-once charge; exactly-once effect on success;
reverse-order undo; no new work after cancel; the demo inventory, payment, and
shipping services.

## Not yet claimed

No effect properties are stated for this slice yet.

## Open questions

- Which effects are in scope? (Reserve, charge, ship; and their undos.)
- What does "at-most-once" mean when a downstream service does not honour the
  key?
- How are effects observed? (Service counters, an external ledger, or both.)
- Does a compensated run leave zero net effect?
- What does a cancelled run guarantee about effects already applied?

## Out of scope

HTTP API and persistence across restart (Slice 6).
