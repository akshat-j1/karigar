# Phase 6.5 Android run sheet

**Pending physical run.** Use fresh synthetic fixtures on `karigar-dev` and note the branch/commit, handset, Android version, network, and date in the [device log](DEVICE_TEST_LOG.md). Use a temporary demo password. [Fixture setup](DEMO_GUIDE.md#1-prepare-clean-demo-fixtures-karigar-dev-only)

1. Enable USB debugging, connect the phone, and accept its authorization prompt. Build and install the connected debug APK from the repo root.

   ```sh
   adb devices -l
   flutter build apk --debug --dart-define-from-file=.env.dev.json
   adb install -r build/app/outputs/flutter-apk/app-debug.apk
   adb shell am start -n com.karigar.teammate/.MainActivity
   ```

2. Select **हिन्दी**, sign in as `demo-seller-fresh@demo.karigar.example.com`, and open Seller Studio. Enable spoken replies in Shop settings, return to the Studio mic, and choose **Allow while using the app** when Android prompts. Record any typed or device-speech fallback.
3. **“मेरी दुकान बनाओ नाम कला कुंभ”** → Studio transcribes the request and asks for the artisan name. If it asks for the shop name too, answer **कला कुंभ** and note the extra turn.
4. **“मीरा कुम्हार”** → Confirm that the card shows both names before tapping **Confirm & Save**. Submit verification using **Jaipur / Pottery** and check the pending status.
5. **“नया उत्पाद जोड़ो मिट्टी का दीया”** → Answer the requested slots with **pottery**, **450**, **5**, and **हाथ से बने मिट्टी के दीये**. If asked again for a title, say **मिट्टी का दीया**. Check the proposed INR price and stock.
6. **“नहीं, चार सौ रुपये”** → Use the confirmation card’s voice correction control. Expect a revised proposal at **₹400**, with stock **5**. Confirm once and check the listing is pending review.
7. Open the pending listing’s photo action, capture a photo with **Camera**, and check that the preview and quality tips appear. Upload and verify the photo on the listing. Repeat with **Gallery** if capture fails and record the fallback.
8. As the buyer, verify the listing is hidden before review. As the seeded admin, approve the seller and check the listing still needs its own approval. Approve the listing separately, sign in as the buyer again, and find that exact listing.
9. Add one **मिट्टी का दीया** to cart, check the demo payment label, and place the order. Check the receipt and stock **5 → 4**. A fresh seller should have exactly one order today.
10. Sign back in as the fresh seller. **“आज कितने ऑर्डर आए?”** → Expect **“आज आपको 1 डेमो ऑर्डर मिले।”** Verify the same order in Orders. Note reply audio, response time, and whether playback triggers the mic.
11. Enable airplane mode and disable Wi-Fi. Try the mic and the editable typed command. The connected order query should offer a retry if the read fails. Open Local Demo Mode and verify the demo label and typed Orders path. Reconnect and check the original order count.
12. Record observed results and deviations in [DEVICE_TEST_LOG.md](DEVICE_TEST_LOG.md), including the transcript, expected/actual result, and any fallback. Use a separate run for any tests you could not reach.
