# Roadmap

Build in thin vertical slices. Launch prompts live in `prompts/`. Current verification lives in [HANDOFF.md](HANDOFF.md).

## Demonstration goal (spine S3)

Seller speaks in Hindi → AI creates shop and product → seller confirms → admin approves → product appears in the buyer's Pinterest-style feed → buyer places a demo order → seller checks orders by voice.

## Spine milestones (checked before a phase is "done")

- **S1, end of Phase 1 (typed path, real backend):** user A signs up as seller, creates a shop and a product by typing; a second account (admin or SQL) approves; user B sees it in the feed on another device/session; B places a demo order; A sees it in Seller Studio. Demo mode still works with no keys.
- **S2, end of Phase 2 (voice):** the same journey where A creates shop and product by speaking Hindi (and Hinglish/English), with confirmation and a correction ("नहीं, पच्चीस रुपये"), and asks "आज कितने ऑर्डर आए?".
- **S3, end of Phase 6:** the full demonstration goal on a real Android device, recorded.

## Phase map

| Phase | Outcome | Depends on |
| --- | --- | --- |
| 1 Authentication and shared backend (highest priority) | Supabase auth + DB + storage + RLS; local demo data replaced by shared data, demo mode retained | baseline green |
| 2 Voice-first Seller Studio | Create shops/products by speech; Sarvam STT + Groq; Hindi/English/Hinglish; confirmations, corrections, voice navigation; optional TTS and hands-free (off by default) | 1 |
| 3 Seller verification and business tools | Voice-guided onboarding, photo upload with quality guidance, admin approval, orders/inventory/earnings/basic khata | 1, 2 |
| 4 Pinterest-style buyer marketplace | Masonry feed polish, artisan storefronts/image stories, search/categories/saves/follows, multi-shop cart and simulated checkout with buyer receipts | 1, 3 |
| 5 Multilingual expansion and polish | Complete Hindi/English, Marathi then others as verified, animations, accessibility, performance, real-device voice tests | 2–4 |
| 6 Integration, testing, hackathon demo | Seller-to-buyer journey, permissions/security/error handling, fallbacks, signed release APK, recorded demo | all |
| 6.5 Verify and fix | Audit implemented capabilities, rerun the gates and connected spine, and fix only release blockers | 6 |
| 7 Saathi | Hindi-first conversation, editable transcript, safe confirmations, typed fallback and answers grounded in shop data | 6.5 |
| 8 AI Product Photo Studio | Camera/gallery, bounded photo processing and editable photo-based listing suggestions | 6.5, 7 for Saathi integration |
| 9H Hackathon ship | Freeze scope, verify the phone and web spine, prepare APK and recording, submit | 6.5, 7, 8 |
| 9 Authentication, seller verification and moderation | Post-hackathon identity and moderation work | 9H |
| 10 Production readiness and scaling | Post-hackathon production hardening and operations | 9 |

Phases 3 and 4 can overlap after Phase 1 if two developers are working: seller side and buyer side share only the repositories.

## Slice checklists

Detailed slices with acceptance checks are in:

- `prompts/01-phase1-backend-auth.md`
- `prompts/02-phase2-voice-seller-studio.md`
- `prompts/03-phase3-verification-business-tools.md`
- `prompts/04-phase4-buyer-marketplace.md`
- `prompts/05-phase5-multilingual-polish.md`
- `prompts/06-phase6-integration-demo.md`
- Phase 6.5 [verification handoff](HANDOFF.md) and [feature audit](FEATURE_AUDIT.md)
- [07-saathi.md](../prompts/07-saathi.md)
- [08-photo-studio.md](../prompts/08-photo-studio.md)
- [09-hackathon-ship.md](../prompts/09-hackathon-ship.md)
- [10-post-hackathon-phase9-10.md](../prompts/10-post-hackathon-phase9-10.md)

## Cut line if time runs out

Keep: S1 → S2 → S3 path, demo mode fallback, Hindi/English. Cut first: short videos, Marathi and other languages, hands-free mode, TTS, khata beyond a simple ledger list. Image-first artisan stories and shop follows are implemented in Phase 4 while short video playback remains deferred.
