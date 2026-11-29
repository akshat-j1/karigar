# Phase 7c — Complete the Seller side and make the whole app navigable by voice  [TOP PRIORITY WITH 07]

Branch: `phase-7-saathi` (same branch as `07-saathi.md`; run after S1–S5, or interleave). Read `AGENTS.md`, `CLAUDE.md`, `docs/HANDOFF.md`, `docs/FEATURE_AUDIT.md`, `lib/src/core/contracts/voice_contract.dart`, `lib/src/core/widgets/voice_sheet.dart`, `lib/src/features/seller/seller_home.dart` (1,087 lines — the nav hub), `seller_business_page.dart`, `seller_admin_page.dart`, `supabase/functions/_shared/intents.ts`, `supabase/functions/voice-interpret/handler.ts`. Follow the slice loop in `CLAUDE.md`.

## Goal
Everything a seller can do by tapping, they can do by talking to Saathi, with no dead ends: "ऑर्डर दिखाओ", "स्टॉक खोलो", "खाता खोलो", "वापस जाओ", "नया प्रोडक्ट जोड़ो". The Seller area has no unfinished screens, placeholders, or demo-only buttons. A first-time seller can run the whole business from one persistent Saathi button.

## Facts found in the code (verify, then build on them)
- Dart `SellerIntent` already has `navigate` and `photoAction`, but the server `intents.ts` list has no navigation/photo intents → the server can't produce them yet.
- `updateProductPrice` is listed on the server but missing from `MutationIntent`.
- `seller_home.dart` owns navigation via `adaptiveMarketRoute(...)` to Admin and Business pages.

## Hard rules
- **Navigation is read-only and needs no confirmation**, but it must come from a fixed allowlist of destinations (an enum), never a free-form route string from the LLM. Unknown destination → Saathi says what it can open.
- All writes still go through confirmation + `pending_actions` + audit log. Voice never skips a confirmation.
- Typed/touch path remains for everything. UI strings in ARB (`en`, `hi`). Demo mode keeps working. Respect `LanguageCapabilities` (Marathi typed-only).

## Slices
**N1. Seller feature inventory.** In `docs/SELLER_COMPLETENESS.md` list every seller screen/action (onboarding, shop edit, product add/edit/delete-draft, photos, stock, price, orders list + status transitions, earnings, khata add/payment/receivable, verification status, language switch, logout, help). For each: works on real backend? has voice path? has empty/error/loading state? any placeholder text, dead button, demo-only behaviour? Fix every gap you can in this phase; list the rest in HANDOFF.

**N2. Destination registry.** Single `SellerDestination` enum + registry in `core/` (home, orders, order detail by id, products, product editor (new/existing), stock, earnings, khata, verification, shop settings, photo coach, help, language, back, close) with Hindi/English/Hinglish aliases. Server returns `intent=navigate` with `destination` (+ optional `product`/`order` ref); Dart maps it through the registry. Add to `intents.ts` + prompt + validation; deterministic fallback handles the common phrases offline ("ऑर्डर खोलो", "open stock", "पीछे जाओ").

**N3. Deep actions by voice.** Compose navigation with context: "इस कटोरे की कीमत बदलो" opens the editor for that product with price focused and read-back; "आज के ऑर्डर दिखाओ" opens the orders screen filtered to today; "रमेश का खाता खोलो" opens that khata entry. Order status changes by voice ("ऑर्डर 12 भेज दिया") use the existing `seller_transition_order` through a confirmed action, with stock restore on cancel unchanged.

**N4. Persistent Saathi.** One always-reachable Saathi button across every seller screen (not just home), 48 dp+ target, consistent position, state indicator (listening/thinking/speaking), tap-to-talk plus optional hands-free (opt-in, existing caps). Context-aware suggestions chips per screen in Hindi ("आज के ऑर्डर", "स्टॉक कम है?"), so sellers who don't know what to say can tap. First-run guided tour by Saathi (3 short spoken/text steps, skippable, remembered).

**N5. "I'm lost" safety net.** "मदद" / "क्या कर सकते हो?" lists what Saathi can do on the current screen; unknown commands get a friendly "यह मैं अभी नहीं कर सकता, लेकिन ये कर सकता हूँ…" with tappable options, never a dead end or a raw error. "वापस जाओ"/"रद्द करो" always works.

**N6. Finish the seller screens.** Using N1's list, complete: product edit/delete-draft flows, empty states with a Saathi prompt, order detail + transitions, khata list with balances (received vs outstanding, no "profit" labels), earnings page consistent with Saathi's SQL answers, verification status with plain-language reasons, shop-edit (name/description/city) all reachable by voice and touch. Remove or hide anything still placeholder before the freeze.

**N7. Tests.** Widget tests (fakes, offline): each destination reachable by typed phrase and by deterministic voice fallback; navigation + write combos; "back" from every depth; unknown destination → help; no navigation to destinations the seller isn't allowed (e.g. admin pages for non-admins). Add ≥ 25 navigation/seller utterances to `supabase/functions/_shared/fixtures/saathi_utterances.json` (Hindi, Hinglish, English). `docs/SELLER_VOICE_DEVICE_SCRIPT.md`: the phrases a human speaks on the phone to traverse the entire seller area, expected result each, results Pending.

## Exit criteria
- [ ] Every seller screen has a voice path and a touch path; `docs/SELLER_COMPLETENESS.md` has zero "placeholder/dead button" rows (or they are hidden).
- [ ] Navigation uses only the allowlisted enum; server validates; admin destinations unreachable for non-admins.
- [ ] Saathi button present on every seller screen; context chips in Hindi/English.
- [ ] Gate green with real output in HANDOFF; `prompts/review-phase.md` run in a fresh session.
- [ ] Device script written; results honestly Pending until a human runs it.

Self-loop rules as in `CLAUDE.md`.
