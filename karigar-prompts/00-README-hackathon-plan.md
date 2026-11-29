# Karigar — Hackathon Sprint Plan (Scaler × Flow "Build for Bharat", Round 2)

Deadline: **Mon 30 Nov** (dashboard timer showed ~25 h at Sun 22:39 IST).
Brief says: *"One core flow that works end to end. Not a full product."*
So: the 5-phase roadmap is the **vision**; for the submission we ship a **narrow, bulletproof slice** and pitch the rest as roadmap.

## What the repo already has (from reading the zip, not from the docs alone)
- Phase 6 merged; 79 Flutter tests, 8 Deno tests, 5 SQL/RLS suites reported green. **Zero physical-device verification** (`DEVICE_TEST_LOG.md` is all "Pending").
- Voice stack: `voice-transcribe` (Sarvam saaras:v4) → `voice-interpret` (Groq gpt-oss-120b + deterministic fallback) → `actions-execute` (HMAC single-use confirmation) → `voice-speak` (Bulbul v3).
- Gaps spotted in `supabase/functions/_shared/intents.ts` (verify in 06.5): `updateProductPrice` is a listed intent but is **not** in `MutationIntent`; no sales-summary / top-product / low-stock / edit-shop intents; only 3 categories (pottery, textiles, decor). `WisprSpeechServiceStub` is inert.
- `CLAUDE.md` + `docs/HANDOFF.md` + `prompts/` self-loop system already exists. The prompts below plug into it.

## PRIORITY ORDER (updated 29 Nov 23:12)
1. **Saathi fully functional** (`07-saathi.md`) — conversation, corrections, real-data answers, safe confirmed actions.
2. **Seller side complete + effortless voice navigation** (`07c-seller-complete-and-voice-nav.md`).
3. Wispr Flow input path (`07b`), small.
4. Photo Studio (`08`) is now **optional/stretch**: run P1–P4 only if Saathi + seller are green by Mon 13:00. Run it in a separate session; don't let it block 07/07c.
5. Ship (`09`) is mandatory regardless.

## The ONE flow we demo (the spine)
> Seller (Hindi, by voice) → Saathi creates shop → adds product by talking + photo → Saathi suggests title/description → seller says "haan" → admin approves → product in buyer feed → buyer places demo order → seller asks "aaj kitne order aaye?" and Saathi answers from real data.

Everything we build must make this flow faster, more reliable, or more impressive. Anything else is cut.

## Cut list (do NOT start before submission)
- Phone-OTP auth, real payments, Marathi voice, Wispr/Azure adapters beyond stubs, AI background removal / generative image edits, report+appeal workflows, maps.
- Phase 9/10 full prompts are in `10-post-hackathon-phase9-10.md` — for after submission.

## Timeline (IST)
| When | Block | Prompt | Needs human? |
|---|---|---|---|
| Sun 22:45 – 00:30 | Verify + fix baseline (time-box 90 min) | `065-verify-and-fix.md` | Yes: phone + `.env.dev.json` |
| Sun night (agents loop while you sleep) | Saathi slices S1–S6 | `07-saathi.md` | Sarvam/Groq secrets set |
| Sun night, parallel branch | Photo Studio P1–P4 | `08-photo-studio.md` | If vision provider needs a key |
| Mon 08:00 – 13:00 | Real-phone testing of Saathi, fix, finish S7–S10, P5–P6 | 07 + 08 | Yes: phone, Hindi speaker |
| Mon 13:00 – 18:00 | Merge, spine on 2 devices, release APK, web fallback link | `09-hackathon-ship.md` | Yes |
| **Mon 18:00** | **FEATURE FREEZE** | | |
| Mon 18:00 – 22:00 | Demo video, submission text, final reset/seed | `09-hackathon-ship.md` | Yes |
| Mon 22:00 | **Submit.** 1.5 h buffer. | | |

## Running it with 3 people
- Branch A `phase-7-saathi` (agent 1), Branch B `phase-8-photo-studio` (agent 2). They touch different files except `seller_photo_dialog.dart` and the voice sheet; P5 (Saathi↔photo integration) runs **after** both merge.
- Person 3: device testing, Hindi test utterances, demo script, video, submission. This is the highest-leverage human role.
- Paste prompts into a **fresh session per prompt**. Run `prompts/review-phase.md` in another fresh session before merging each branch.

## Questions I need answered (defaults in brackets, prompts assume these)
1. **Does the hackathon require or reward using Wispr/Flow?** (Assumed: no hard requirement; Sarvam stays. The doc says there is no usable Wispr API. If judging rewards it, tell me and I'll write a "Wispr Flow as the input path" prompt.)
2. **Which theme did you pick, and what are the judging criteria + submission format** (video? live URL? APK? repo?) — the dashboard cut off after "Pick one theme". Paste that text. [Assumed: commerce / small business; deliverables = repo + demo video + working build.]
3. **Do you have a physical Android phone + USB debugging, and is `karigar-dev` Supabase linked with Sarvam + Groq secrets set?** [Assumed: yes to phone; secrets state unknown → 06.5 checks.]
4. **Which coding agent** (Claude Code / Antigravity / other)? [Prompts are tool-agnostic and follow the existing slice loop.]
5. **Are judges expected to try it themselves?** If yes we also ship a hosted Flutter-web build (mic works on HTTPS) so they don't need an APK. [Assumed: yes, cheap insurance — included in `09`.]
