# Implementation Plan

Roadmap from the validated baseline toward the full Karigar marketplace:

1. **Supabase foundation & Auth**: Integrate `supabase_flutter` behind `AuthRepository`, `SellerRepository`, `CatalogRepository`, `OrderRepository`, and `CartRepository`; add phone/email authentication and role-aware session hydration while retaining local demo mode for offline previews.
2. **Database schema, RLS & Storage**: Provision `profiles`, `seller_profiles`, `products`, `product_media`, `saved_items`, `social_posts`, `orders`, and `order_items` with RLS enforcing independent seller and product approval checks and atomic stock-checked checkout RPCs.
3. **Seller Studio workflows**: Build shop onboarding, product creation with multi-image upload, moderation status views, and order fulfillment state transitions.
4. **Buyer discovery & cart**: Add multi-item cart/checkout UI, artisan profile pages, and short-form craft stories (`SocialPost`).
5. **Voice AI & TTS pipeline**: Connect backend Edge Functions for Sarvam AI / Wispr Flow transcription, structured Groq intent extraction with confirmation prompts, and Sarvam / Azure TTS playback.
6. **Expanded Indian languages**: Populate ARB localizations and verify STT/AI/TTS capabilities for Marathi, Kannada, Tamil, Telugu, Bengali, Gujarati, and Malayalam.
