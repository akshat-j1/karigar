---
description: Resume Karigar work from docs/HANDOFF.md
---

Resume work on Karigar.

1. Read `CLAUDE.md`, `docs/HANDOFF.md`, and the phase prompt named as current in HANDOFF.
2. `git status`, `git log --oneline -10`, current branch. If the tree is dirty, say what is uncommitted before touching it.
3. Run the gate (format check, `flutter analyze`, `flutter test`). Report the result. If red, fix that first.
4. State in 5 lines: current phase and slice, what is blocked, what you will do next, assumptions.
5. Continue the slice loop from `CLAUDE.md` until the phase exit criteria pass, you are blocked on a human, or the session is ending (then run /handoff).
