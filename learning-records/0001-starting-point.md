# 0001 — Starting point: can read a spec’s spine

- **Date:** 2026-12-07
- **Status:** active
- **Lesson:** [01 — TLA+ in one page](../lessons/0001-tla-core-ideas.html)

## Context

The user asked for TLA+ core ideas, “not in deep”, and confirmed the mission: read and explain `Durable.tla`. They built the durable workflow engine in TypeScript with SQLite, retries, leases, sagas, and an append-only event log. They have a TLA+ spec in the repo but had not yet studied TLA+.

## What the user likely already knows

- State machines, queues, leases, retries, and crash recovery from building the engine.
- TypeScript and SQLite; comfortable reading code.
- The engine’s own vocabulary (`Run`, `Step`, `Attempt`, `Transition`) from `docs/GLOSSARY.md`.

## Zone of proximal development

Lesson 01 assumes:

- The user can read the shape of `Init`, `Next`, and `Spec`.
- The user does not yet need to write TLA+ from scratch.
- The user does not yet know stuttering, fairness, or how TLC reports a counterexample.

The lesson therefore teaches only:

1. A spec is a set of behaviours.
2. `Init` / `Next` / `[][Next]_vars` / `Fairness`.
3. Safety vs. liveness.
4. How to map those ideas onto `Durable.tla`.

## Evidence

Pending: the five-question quiz at the end of Lesson 01. Update this record when the results are known.

## Implications for the next session

- **If the quiz is strong (4–5/5):** go to TLC. Show a real counterexample trace, then trace it back to a `Next` action in `Durable.tla`.
- **If the quiz is weak (0–3/5):** repeat the spine with a tiny hour-clock spec, then return to `Durable.tla`. Do not add fairness yet.
- **Either way:** keep the next lesson under ~15 minutes and tie it to one property the user cares about (likely `Liveness` or `AppendOnly`).

## Non-obvious insight to preserve

The terminal stuttering step (`Done == AllDone /\ UNCHANGED vars`) is the piece most likely to confuse a programmer. It looks like a deadlock but is the opposite: it is what lets a finished spec keep taking steps. Revisit it explicitly when teaching TLC traces.
