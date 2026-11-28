---
description: Write the handoff so the next developer can start cold
---

Prepare the handoff.

1. Run the gate and record the result with today's date.
2. Commit or stash nothing silently: list uncommitted work and commit finished slices (one slice per commit).
3. Update `docs/HANDOFF.md` with scoped edits: snapshot (phase, slice, gate, device status, Supabase/secret state without values), what changed this session (files, migrations, functions), what works vs stubbed, "In progress", "Blocked / Needs human", one exact next step, and one appended line in the session log.
4. Make sure `docs/DECISIONS.md`, `CURRENT_STATUS.md` and `SETUP.md` reflect anything that changed.
5. Reply with a 6-line summary a teammate can read in 20 seconds.
