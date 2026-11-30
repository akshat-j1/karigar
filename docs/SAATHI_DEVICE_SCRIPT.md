# Saathi Android smoke script

**Results pending.** Use a synthetic seller and stock two listings in the connected dev environment after the hosted rollout. Record the commit, function versions, Android version, keyboard and network.

| Input | Expected result | Result |
| --- | --- | --- |
| Native mic · “आज कितने ऑर्डर आए?” | Compare the reply with the same seller's SQL order count. Record mic-release to first spoken word. | Pending |
| Wispr Flow or keyboard · “आज कितने ऑर्डर आए?” | Wait for the final text, then tap Continue. The same count appears. Try a pause during dictation with default settings. | Pending |
| “कीमत तीन सौ पचास रुपये कर दो” | Saathi asks which product. Give the exact title, check ₹350 and the listing on the review card, edit the amount and confirm. Verify inventory and approval remain unchanged. | Pending |
| “नया उत्पाद जोड़ो” followed by “अरे रहने दो भैया” | Saathi closes the draft. Refresh Products and check that no new listing appears. | Pending |
| “स्टॉक खोलो” then “वापस जाओ” | Inventory opens without a review card. Back returns to Seller Home. | Pending |
| Deny mic permission, then switch to Marathi | Typed input remains available in both cases. Verify language persists after restart. | Pending |

Continue through the [full device run](DEVICE_RUN_SHEET.md) and [seller route traversal](SELLER_VOICE_DEVICE_SCRIPT.md).

## Microphone permission recovery check (5 steps)
1. Fresh install -> tap or hold the mic button -> Android runtime permission dialog appears; tap **Deny** and confirm typed/Wispr Flow input still works.
2. Tap or hold the mic button again -> system prompt re-appears; tap **Don't allow** (permanently deny).
3. Tap or hold the mic button again -> Karigar shows the settings prompt with an **Open settings** button (no generic or raw error).
4. Tap **Open settings** -> enable **Microphone** permission -> return to Karigar.
5. Tap or hold the mic button -> capture starts and transcribes normally.

## Two-minute speaker and dictation check

1. **0:00–0:25.** Launch the debug build on Android and select Hindi. Turn on **Read replies aloud**, raise media volume, and check the phone speaker is selected. Ask “आज कितने ऑर्डर आए?” from a seeded seller account. Record the displayed count and the time from mic release to the first audible word.
2. **0:25–0:55.** Ask a missing-field question such as “नई दुकान बनानी है” on the fresh fixture. Let Saathi finish speaking before you answer. Check the mic icon and speak a short response. Say “बस” on the next listening turn. Repeat with eight seconds of silence and check capture stops.
3. **0:55–1:25.** In Demo Mode, disable connectivity and repeat a script step in Hindi. Verify device speech with the Hindi voice installed. If the phone shows a missing-voice message, record the Android TTS engine and locale pack in use. Repeat in Marathi if its voice pack is installed.
4. **1:25–2:00.** Deny mic permission and dictate one full utterance in the typed field with Wispr Flow. Pause mid-sentence and confirm the default settings leave the editor open. Continue once and confirm one reply. Record recovery via **Open settings** and capture a browser **Tap to hear** result separately if autoplay is blocked.
