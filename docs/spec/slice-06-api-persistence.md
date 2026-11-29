# Slice 6 — API and Persistence

> **Status:** `planned` — no properties are stated yet.
>
> **Depends on:** Slices 1–5.
>
> **Vocabulary:** [`../GLOSSARY.md`](../GLOSSARY.md).

## Scope

`createRun` idempotency; listing and filtering; events; cancellation;
validation; persistence across a database reopen.

## Not yet claimed

No invariants are stated for this slice yet.

## Open questions

- What are the HTTP status codes and error shapes?
- What is the pagination contract?
- What is the persistence guarantee across process restart?
- What is the schema migration policy?
- Which API behaviours are already covered by `tests/api.test.ts` and
  `tests/persistence.test.ts`?

## Out of scope

Engine internals already specified in Slices 1–5.
