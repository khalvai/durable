# Mission: read and explain `Durable.tla`

## Why

The user is building a durable workflow engine for a Software Verification subject. They want to read the TLA+ specification in `Durable.tla` and explain its guarantees to someone else — not become a TLA+ theorist.

## Success looks like

The user can:

- Point at `Init`, `Next`, `vars`, and `Spec` and say what each one does.
- Explain why `[][Next]_vars` permits stuttering, and why that matters for a finished or crashed system.
- Classify the main properties in `Durable.tla` as safety or liveness.
- Explain in plain English what `Fairness` assumes, and why liveness needs it.
- Read a TLC counterexample trace and say which property it breaks (next lesson).

## In scope

- The state-machine mental model.
- Safety vs. liveness.
- Weak and strong fairness at a headline level.
- How to read a spec: variables, `Init`, `Next`, `vars`, `Spec`, properties.
- TLC as a model checker: what it explores and what a counterexample is.
- Grounding every idea in `Durable.tla`.

## Out of scope (for now)

- Refinement and implementation mappings.
- TLAPS proofs.
- PlusCal.
- Deep set theory, functions, records, and `EXCEPT`.
- TLC internals and model configuration.
- Proving distributed algorithms correct.

## Constraints

- The user asked for **core ideas, not in deep**. Lessons should be short and stay inside working memory.
- Every lesson should give one tangible win tied to reading `Durable.tla`.
- Prefer the Durable spec over generic toy examples after the first lesson.

## Revision history

- 2026-12-07 — Mission created after the user confirmed: "Read and explain Durable.tla."
