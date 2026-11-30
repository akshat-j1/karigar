# Karigar — Demo Video Script (≈ 3 min)

Theme: **Livelihoods and small business.** Tool: **Wispr Flow** for dictation + Saathi voice agent.
Setup before recording: reseed demo data, Hindi UI selected, tips off, phone on Do Not Disturb, volume up, screen recording on. Say each line at natural speed. Pause until Saathi finishes speaking.

Persona: **Meera**, a potter in Jaipur, runs a small shop with a phone and no time to type.

---

## 0. Opening (voiceover, 15 s, over the login screen)
"Millions of Indian artisans run their business on a phone, but typing in English forms is hard. Karigar lets them just talk. Meet Meera."

Tap **Continue in demo**.

## 1. Create the shop (30 s)
| You say | Saathi shows (checklist) | Saathi replies (Hindi UI) |
|---|---|---|
| "नमस्ते साथी, मेरी नई दुकान बनानी है" | ○ Shop name ○ City ○ Craft | "नमस्ते मीरा जी! दुकान का नाम क्या रखना है?" |
| "मीरा पॉटरी" | ✓ Shop name: मीरा पॉटरी | "ठीक है। दुकान किस शहर में है?" |
| "Jaipur mein hai, aur kaam mitti ke bartan ka hai" | ✓ City: जयपुर ✓ Craft: मिट्टी के बर्तन | "समझ गया। जयपुर, मिट्टी के बर्तन। सब सही है, बना दूँ?" |
| "हाँ बना दो" | Summary card → Confirmed | "आपकी दुकान मीरा पॉटरी बन गई है।" |

## 2. Add a product with a mid-way correction (50 s) — the key moment
| You say | Checklist | Saathi replies |
|---|---|---|
| "एक नया प्रोडक्ट जोड़ो, हाथ से बना मिट्टी का कुल्हड़" | ✓ Name: मिट्टी का कुल्हड़ ○ Price ○ Category ○ Stock | "कुल्हड़ की कीमत कितनी रखनी है?" |
| "ek kulhad ka daam do sau rupaye" | ✓ Price: ₹200 | "₹200। कितने पीस हैं?" |
| "बारह पीस हैं" | ✓ Stock: 12 | "12 पीस। कैटेगरी क्या रखें?" |
| "bhai category to textile hai" *(deliberate mix; shows Saathi accepting any language)* | ✓ Category: वस्त्र | "ठीक है, कैटेगरी वस्त्र।" |
| **"नहीं नहीं, कीमत दो सौ पचास कर दो और कैटेगरी मिट्टी के बर्तन"** *(correction of two earlier steps)* | ✓ Price: ₹250 *(highlight)* ✓ Category: मिट्टी के बर्तन *(highlight)* | "ठीक किया। कीमत ₹250 और कैटेगरी मिट्टी के बर्तन।" |
| *(summary card appears)* | Card in Hindi UI: नाम, कीमत ₹250, स्टॉक 12, कैटेगरी | "यह रहा सारांश। जोड़ दूँ?" |
| "हाँ जोड़ दो" | Saved → pending approval | "कुल्हड़ जोड़ दिया गया। अब यह जाँच के लिए गया है।" |

Voiceover: "Meera mixed languages and changed her mind twice. Saathi understood, fixed it, and only saved after she said yes."

*(Optional 10 s: switch app language to English and show the same summary card reads "Category: Pottery", not mixed text.)*

## 3. Admin approves (15 s)
Switch to **Admin** (demo shortcut) → open pending list → tap **Approve** on "मिट्टी का कुल्हड़".
Voiceover: "Every listing is checked before buyers see it."

## 4. Buyer orders (25 s)
Switch to **Buyer** mode → the kulhad shows in the feed under Meera Pottery → open → **Add to cart** → **Demo checkout** → order placed.
Voiceover: "A buyer finds her product and places an order."

## 5. Seller asks about business (25 s)
Back to Seller. Tap mic.
| You say | Saathi replies |
|---|---|
| "आज कितने ऑर्डर आए?" | "आज आपके 1 ऑर्डर आए हैं, मिट्टी का कुल्हड़, ₹250।" *(number comes from the database)* |
| "अब कुल्हड़ की कीमत तीन सौ कर दो" | "कुल्हड़ की कीमत ₹250 से ₹300 कर दूँ?" |
| "रहने दो" | "ठीक है, कुछ नहीं बदला।" |

Voiceover: "Numbers always come from her real data, and she can cancel any time."



## 6. Close (10 s, voiceover over the home screen)
"Karigar: a voice-first shop for artisans. Speak in your language, confirm in your language, grow your livelihood."

---

## Fallback rules while recording
- If Saathi mishears a line, say "रहने दो" and repeat; cut in editing.
- Keep one retake buffer per section; record sections separately and stitch.
- If speech output fails on the day, the device-TTS fallback (Prompt A) still speaks; if even that fails, record voiceover over the replies.

## Lines the scripted demo layer must match (for `demo_script.json`)
Each row above is one entry. Include the Hindi, Hinglish and English variants of each line, for example:
- create shop: "नमस्ते साथी मेरी नई दुकान बनानी है" / "meri nayi dukaan banani hai" / "I want to create a new shop"
- price correction: "कीमत दो सौ पचास कर दो" / "price 250 kar do" / "change price to 250"
- orders: "आज कितने ऑर्डर आए" / "aaj kitne order aaye" / "how many orders today"
- cancel: "रहने दो" / "rehne do" / "cancel"
- confirm: "हाँ बना दो / जोड़ दो / कर दो" / "haan kar do" / "yes confirm"