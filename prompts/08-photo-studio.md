# Phase 8 — AI Product Photo Studio (hackathon-sized)

Branch: `phase-8-photo-studio` (parallel to Phase 7; P5 runs after both merge). Read `CLAUDE.md`, `AGENTS.md`, `docs/HANDOFF.md`, `lib/src/core/photos/photo_preparation.dart`, `lib/src/features/seller/seller_photo_dialog.dart`, `supabase/migrations/*product_media*`, `*product_photo_budget*`, and the existing `PhotoQualityReport`. Follow the slice loop in `CLAUDE.md`. Verify vendor docs before choosing models.

## Goal
Seller takes a phone photo → app coaches (blur/light/framing) → optional safe enhancement → AI suggests title, description (EN + HI) and category → seller reviews/edits/approves → listing draft. **The AI must never change or invent what the product is.**

## Hard constraints
- Original photo is always kept; enhancement is optional, shown as before/after, stored as a separate asset, and flagged `enhanced=true` in metadata.
- **No generative edits** (no inpainting, no re-rendering the object, no pattern/colour changes). Allowed: brightness/contrast/white-balance, straighten, crop/pad to square, neutral-background suggestion text. Background removal only as a stretch if a verified provider exists AND it is approved by the human.
- Descriptions must be truthful: only state what is visible or what the seller said. Never invent materials ("pure silver", "silk"), certifications, origin, or "handmade" unless the seller said so. Mark uncertain attributes as suggestions.
- Vision/LLM keys server-side only (Edge Function). Client sends the already-compressed image (existing ≤ 512 KiB JPEG, EXIF stripped). Existing photo budget and rate limits apply; log usage to `ai_usage_events` (stage `vision`) if Phase 7 S6 has landed, else add a TODO in HANDOFF.
- No new paid service without asking the human; if the cheapest viable vision model needs a new key/account, add it to HANDOFF "Needs human" and finish the on-device slices meanwhile.
- UI strings in ARB (`en`, `hi`).

## Slices
**P1. Provider decision (30 min cap).** Check current docs for vision-capable models available through providers we already pay for/use (Groq; Sarvam if applicable). `openai/gpt-oss-120b` is text-only — don't assume it sees images. Pick one, record context/choice/consequence in `docs/DECISIONS.md`, with measured-or-documented latency and cost per image. If none is acceptable, ship P2–P4 (on-device only) and keep suggestions text-driven from the seller's voice description.

**P2. On-device quality analysis.** Extend `PhotoQualityReport` with: blur score (variance of Laplacian), mean brightness + histogram clipping, contrast, subject-centering/crop estimate (edge-density bounding box), aspect ratio, resolution. Run in an isolate; thresholds in one constants file; unit tests on fixture images (blurry, dark, overexposed, good) in `test/fixtures/photos/`. Coaching messages in Hindi/English ("रोशनी कम है — खिड़की के पास रखिए").

**P3. `photo-analyze` Edge Function.** Authenticated, rate-limited, size-capped. Input: image + optional seller transcript + language. Output validated against a strict JSON schema: `{product_type, visible_colors[], visible_materials[] (only if clearly visible), suggested_title_en/hi, description_en/hi, suggested_category (enum = allowed list), quality_issues[], prohibited_flag (bool), uncertainty_notes[], confidence}`. System prompt forbids unverifiable claims. If output fails schema or contains disallowed claims, return a safe minimal result. Offline fixtures + deno tests with a mocked provider; opt-in live test.

**P4. Safe enhancement.** On-device auto-levels (brightness/contrast/white balance), straighten if confident, square crop/pad with soft neutral background. Before/after slider with "Use original / Use enhanced". Store both; upload chosen as primary, keep original private. Widget tests.

**P5. Saathi integration (after Phase 7 + 8 merge).** In the add-product conversation Saathi asks for the photo, shows coaching, then says (Hindi) the suggested title/description and asks "बदलना चाहेंगे?". Seller edits by voice or typing; final draft read back; confirmation → existing `createProduct` pending action. If `prohibited_flag` or restricted category → draft marked for manual review, seller told why in plain Hindi/English; no auto-publish.

**P6. Verification.** Tests with mocked vision for 5 fixture products; failure paths (provider down → coaching only + manual title/description); `docs/PHOTO_STUDIO_DEVICE_SCRIPT.md` for real-camera checks (low light, blur, odd framing), results Pending until a human runs them.

## Exit criteria
- [ ] Gate green with real output in HANDOFF.
- [ ] Original always retained; enhanced optional and labelled.
- [ ] Suggestions never assert unverifiable facts (tested with adversarial fixtures).
- [ ] Works with the provider down (graceful fallback).
- [ ] `prompts/review-phase.md` run in a fresh session.

Self-loop rules as in `CLAUDE.md`.
