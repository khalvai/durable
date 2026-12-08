# Notes

## Preferences

- Wants **core ideas, not in deep**. Keep lessons short and avoid mathematical foundations.
- Wants TLA+ grounded in `Durable.tla`, not abstract examples.
- Mission confirmed 2026-12-07: read and explain `Durable.tla`.

## Teaching notes

- Use `Durable.tla` line references so the user can move between lesson and spec.
- The first lesson deliberately stops at the spine and the safety/liveness distinction. Fairness is introduced as an assumption, not derived.
- The skill’s `MISSION-FORMAT.md`, `RESOURCES-FORMAT.md`, and `LEARNING-RECORD-FORMAT.md` were not present in `.opencode/skills/`, so these files use simple, readable formats.
- Candidate next lesson: stuttering, fairness, and how TLC turns a broken property into a counterexample.
- Candidate later lesson: read the `Durable.tla` properties one by one and connect them to the property IDs in `docs/spec/`.

## Open questions

- How much of the Toolbox/TLC setup does the user want? The lesson only mentions TLC; running it is a separate win.
- Does the user want the lessons in HTML only, or also a short chat summary each time? So far: both.
