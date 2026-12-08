# Resources

High-trust sources for learning TLA+ and for grounding lessons in `Durable.tla`.
Last checked: 2026-12-07.

## Primary

These are the best first sources. Start here before reading anything else.

- **Leslie Lamport, _The TLA+ Video Course_** — <https://lamport.azurewebsites.net/video/videos.html>
  - Lectures 1–2 cover the mental model and the state-machine view. Lecture 1 is 21 min; Lecture 2 is 16 min.
  - Why: from the inventor, designed for programmers, and the closest thing to a canonical introduction.
  - Use for: the state-machine model, `Init`/`Next`/`Spec`, why specs describe behaviours.

- **Leslie Lamport, _Specifying Systems_** — <https://lamport.azurewebsites.net/tla/book.html>
  - Free PDF of the reference book. Chapter 2 is the classic introduction.
  - Why: the definitive written source. Dense, but trustworthy.
  - Use for: precise definitions, the hour-clock example, the meaning of `[][Next]_vars`.

- **Hillel Wayne, _Learn TLA+_** — <https://learntla.com/>
  - A programmer-friendly course in PlusCal and TLA+.
  - Why: lowers the syntax barrier; strong on temporal properties and fairness.
  - Use for: intuition, examples, and the bridge from code to spec.

## Deeper or topic-specific

- **Lamport, _Safety, Liveness, and Fairness_** — <https://lamport.azurewebsites.net/tla/safety-liveness.pdf>
  - Precise mathematical definitions of safety, liveness, and fairness.
  - Use for: checking a claim about `WF`/`SF` or the safety/liveness distinction.

- **Hillel Wayne, “Safety and Liveness Properties”** — <https://www.hillelwayne.com/post/safety-and-liveness/>
  - Examples, lassos, and the practical meaning of a finite counterexample.
  - Use for: explaining safety vs. liveness without mathematics.

- **Hillel Wayne, “Weak and Strong Fairness”** — <https://www.hillelwayne.com/post/fairness/>
  - The difference between `WF` and `SF`, with scheduler examples.
  - Use for: why `Durable.tla` uses `WF_vars`.

- **Lamport, TLA+ cheat sheet (7 pages)** — <https://lamport.azurewebsites.net/tla/summary-standalone.pdf>
  - Official summary of the language and standard modules.
  - Use for: looking up a symbol quickly.

- **TLA+ Foundation documentation** — <https://docs.tlapl.us/>
  - Current documentation and links to the Toolbox, VS Code extension, and tools.
  - Use for: setup and tooling questions.

- **Learn TLA+, “Temporal Properties”** — <https://learntla.com/core/temporal-logic.html>
  - Clear treatment of `[]`, `<>`, `~>`, and fairness.
  - Use for: the temporal operators in `Durable.tla`.

## Local sources

- **`Durable.tla`** — the spec under study. The primary object of every lesson.
- **`docs/spec/`** — the slice-by-slice specification and property register. Use it to connect TLA+ properties to the engine’s own property IDs (`S1`, `L1`, etc.).
- **`docs/GLOSSARY.md`** — the engine’s vocabulary. Use it to keep TLA+ terms aligned with the code’s terms.

## Community

Use these when the question is about taste, tooling, or a real design review — not for a definition you can look up.

- **TLA+ Foundation** — <https://foundation.tlapl.us/>
  - The home of TLA+ after Lamport’s retirement. Links to events, tools, and the community.
- **r/tlaplus** — <https://www.reddit.com/r/tlaplus/>
  - Active practitioner forum. Good for “is this spec idiomatic?” questions.
- **TLA+ Google Group** — <https://groups.google.com/g/tlaplus>
  - Long-running mailing list; searchable archive. Good for tooling and semantics questions.
- **tlaplus on GitHub** — <https://github.com/tlaplus>
  - Source, issues, and examples. Use for bug reports and tool behavior.

## Notes on trust

- Prefer Lamport’s material for definitions and Hillel Wayne’s material for intuition.
- Do not treat a model-checking pass as a proof. TLC checks one finite model; a passing model is evidence, not a theorem.
- When a claim matters, cite the source in the lesson and keep the link here.
