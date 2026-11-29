# Demo guide

This guide supports both an offline/keyless **Local Demo Mode** walk-through and the full **Connected `karigar-dev` S3 walkthrough** (voice onboarding -> admin review -> buyer discovery -> multi-shop demo checkout -> seller order tracking).

## 1. Prepare clean demo fixtures (`karigar-dev` only)

Prerequisites: `.env.dev.json` configured for `karigar-dev` (`qbascxzkjnnkxfmksliz`) and Supabase CLI linked cleanly. Passwords are supplied at runtime via environment variable or prompt—never committed to Git.

```sh
chmod +x scripts/demo_karigar_dev.sh
./scripts/demo_karigar_dev.sh seed
```

Verify current demo rows without touching any other user data:

```sh
./scripts/demo_karigar_dev.sh status
```

Seeded `@demo.karigar.example.com` accounts (clearly labeled `Sample Studio` / `Sample Craft`):

- `demo-seller-fresh@demo.karigar.example.com` — blank artisan account for live Seller Studio creation
- `demo-admin@demo.karigar.example.com` — moderator account (`is_admin = true`)
- `demo-buyer@demo.karigar.example.com` — buyer account with pre-existing shop follow
- `demo-seller-pottery@demo.karigar.example.com` — pre-approved **Sample Studio — Meera Terracotta** (2 approved products + 1 `pending_review` product + studio story + 1 sample order placed today)
- `demo-seller-textiles@demo.karigar.example.com` — pre-approved **Sample Studio — Loom & Dye Collective** (1 approved Kota Doria stole for multi-shop cart splitting)

## 2. Full Connected S3 Walkthrough (English / हिन्दी)

### Step A — Seller creates shop & craft using voice or typed Hindi

1. Open Karigar connected to `karigar-dev`, pick **हिन्दी** or **English** on the language menu, and sign in as `demo-seller-fresh@demo.karigar.example.com`.
2. Switch to **Seller Studio** (`स्टूडियो खोलें` / `Open Seller Studio`).
3. Tap the Studio mic (`स्टूडियो से पूछें` / `Ask Studio`) — or use its built-in **Type command instead** fallback — and run:
   - **Hindi shop command**: `मेरी दुकान बनाओ नाम कला कुंभ`
     - **Expected clarification**: Studio asks for the artisan's name (`शिल्पकार का नाम क्या है?` / `What is the artisan name?`).
     - Reply: `मीरा कुम्हार` -> Studio opens a confirmation sheet -> tap **पुष्टि करके सहेजें** (`Confirm & Save`).
   - Submit shop verification form (city `Jaipur`, craft `Pottery`) -> shop moves to **Pending verification**.
   - **Hindi product command**: `नया उत्पाद जोड़ो मिट्टी का दीया`
     - Follow single-question clarification prompts (`pottery`, `450`, `5`, `हाथ से बने मिट्टी के दीये`) -> confirm on the confirmation card.
     - Expected state: Product is saved as **`Pending review`** and stays **hidden from Buyer Mode**.

### Step B — Independent Admin Approval

1. Sign out and sign in as `demo-admin@demo.karigar.example.com`.
2. Open **Seller Studio -> Admin moderation queue**.
3. Approve the submitted seller shop (`कला कुंभ`) and independently approve the pending listing (`मिट्टी का दीया`). Notice `Sample Craft — Painted Kulhad Set (Pending Review)` stays excluded from Buyer Mode until explicitly approved.

### Step C — Buyer Discovery, Social Feed & Multi-Shop Demo Checkout

1. Sign in as `demo-buyer@demo.karigar.example.com` and open **Buyer Mode**.
2. Browse **For You**, **Following**, and **Studio** stories; search by title/craft (`diya`, `kota`, or Hindi search) and open **Sample Studio — Meera Terracotta** via **Visit shop**.
3. Search for the exact listing created in Step A (**मिट्टी का दीया**) and add one to the cart. For a multi-shop check, also add the seeded **Kota Doria Handloom Stole**. Confirm the cart badge updates.
4. Open **Cart** and check **Demo checkout — no real payment collected**. Complete checkout. If you added the optional stole, verify the two shop order groups.
5. Open **Profile → Order history** and verify the receipt for **कला कुंभ**. Refresh the listing and verify its stock decremented from 5 to 4.

### Step D — Seller Order Verification (`आज कितने ऑर्डर आए?`)

1. Sign back in as `demo-seller-fresh@demo.karigar.example.com`, the seller who created the listing in Step A.
2. Tap the Studio mic and say or type:
   - **Hindi**: `आज कितने ऑर्डर आए?` → **Expected response**: one demo order today for the fresh shop on a clean run.
   - **English**: `How many orders today?` -> **Expected response**: localized count for the active shop.
3. Open **Orders** to inspect the buyer order and confirm stock decrement.

### Step E — 20-second Wispr Flow phone dictation beat (Hindi / Hinglish)

1. Prerequisite on Android 13+ phone: install Wispr Flow, grant Accessibility + overlay ("Display over other apps") + mic permissions, and choose **Hindi** (Devanagari) or **Hinglish** (Latin script) in Flow settings.
2. Tap **Ask Studio** (`स्टूडियो से पूछें`) and tap **⌨️ Dictate with Wispr Flow / keyboard** (optionally toggle **Auto-send after dictation pause** on).
3. Tap Wispr Flow’s floating bubble and speak one Hindi/Hinglish command — for example `naya product mitti ka diya 350 rupaye` or `आज कितने ऑर्डर आए?`.
4. Watch the dictated text land in the multiline field and auto-submit on pause (or tap **Continue**). Confirm that mutating commands still open **Review voice action** with an editable transcript and **Confirm and save**, while `ai_usage_events` logs `input_path = typed_or_flow` without claiming which keyboard was used.

## 3. Offline, Local Demo & Typed Fallback Procedure

- **No keys / offline Demo Mode**: On Welcome (or inside Profile/Shop), tap **Continue in demo mode** (`डेमो डेटा` badge appears on all sample orders, shops, and cards). Multi-shop cart, simulated checkout, Hindi/English/Marathi UI switching, and local studio order queries remain usable without internet.
- **No microphone / noisy room / voice provider error**: Every voice prompt immediately exposes a **Type instead** text sheet and standard manual buttons (`Add product`, `Orders`, `Inventory`, `Khata`) without losing state. If Sarvam/Groq or network fails (`5xx`), Seller Studio enters **Simple Mode** for read-only/typed navigation and blocks unconfirmed state-changing writes safely.
- **Marathi (`मराठी`) Beta**: Full buyer/seller/cart/order UI strings render in Marathi with Indian `₹` formatting; mic capture and TTS gracefully stay disabled (`textToSpeechSupport: unavailable`).

## 4. Quick Demo Reset & Recovery

If a demo run stalls, leaves carts mid-checkout, or needs a clean reset between presentations:

```sh
./scripts/demo_karigar_dev.sh reset
KARIGAR_DEMO_PASSWORD="<temporary-demo-password>" ./scripts/demo_karigar_dev.sh seed
```

Cleanup deletes only `@demo.karigar.example.com` users and their synthetic shops, products, stories, orders, and khata entries—real developer or user data on `karigar-dev` is never modified.
