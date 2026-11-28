# Prompt sequence

Paste one file at a time into Claude Code from the repo root. Each is self-contained and loops until its exit criteria pass, following the slice loop in `CLAUDE.md`.

| Order | File | When it is done |
| --- | --- | --- |
| 0 | `00-audit-and-baseline.md` | Gate verified on a real toolchain, CLAUDE.md corrected, baseline recorded |
| 1 | `01-phase1-backend-auth.md` | Spine S1 passes |
| 2 | `02-phase2-voice-seller-studio.md` | Spine S2 passes |
| 3 | `03-phase3-verification-business-tools.md` | Verification, photos, admin, orders, khata work on backend |
| 4 | `04-phase4-buyer-marketplace.md` | Buyer feed, profiles, search, cart, simulated checkout on backend |
| 5 | `05-phase5-multilingual-polish.md` | Languages, a11y, performance, device log |
| 6 | `06-phase6-integration-demo.md` | Spine S3 recorded, signed APK |
| any | `review-phase.md` | Run at the end of every phase in a fresh session |

Slash commands: `/resume` (continue from HANDOFF), `/handoff` (write the handoff before you stop).

Rules shared by all prompts: gate must be green before a slice is ticked; secrets never in the client; anything blocked on a human goes into HANDOFF "Needs human" and the loop continues with an independent slice; if every remaining slice is blocked, stop and report.
