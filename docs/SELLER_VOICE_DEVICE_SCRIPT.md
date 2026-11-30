# Seller Voice Phone Traversal Script (Phase 7c)

Manual verification script for traversing the entire Karigar Seller Studio by voice on an Android phone (connected to `karigar-dev` or Demo Mode).

**Status:** Pending physical device run.

| Step | Phrase to speak / dictate | Screen / context | Expected result | Phone result |
| --- | --- | --- | --- | --- |
| 1 | *(First launch)* | Seller Home | 3-step Saathi guided tour appears (`1/3`), can step through (`Next`) or `Skip`, and stays dismissed after restart. | Pending |
| 2 | `मदद` / `What can you do?` | Seller Home | Opens `"What Saathi can do here"` sheet with context-aware tappable chips and `"Go back"`. | Pending |
| 3 | `दुकान सेटिंग्स खोलो` / `Open shop settings` | Seller Home | Opens Shop Settings editor (respecting verification lock notice if shop is submitted/approved). | Pending |
| 4 | `सत्यापन स्थिति` / `Is my shop approved?` | Seller Home | Speaks/shows plain-language verification status and review reason (if any). | Pending |
| 5 | `सत्यापन खोलो` / `Open verification` | Seller Home | Switches to Shop tab and opens verification onboarding if unsubmitted/rejected, or shows status summary. | Pending |
| 6 | `प्रोडक्ट जोड़ने वाला पेज खोलो` | Seller Home | Opens Product Editor dialog (or Create Shop if no shop exists yet). | Pending |
| 7 | `नया उत्पाद जोड़ो` | Seller Home | Guides single-question slot clarification → editable transcript confirmation card → saves as `Pending review`. | Pending |
| 8 | `इस कटोरे की कीमत बदलो` | Seller Home | Matches the bowl listing and opens Edit Product with the `Price (₹)` field focused. | Pending |
| 9 | `फोटो कोच खोलो` / `Open photo coach` | Seller Home | Opens Product Photo dialog with Camera / Gallery picker and local quality coaching. | Pending |
| 10 | `स्टॉक खोलो` / `Open stock` | Seller Home | Opens Seller Tools scrolled to Inventory, with persistent Saathi dock (`48dp+` button + context chips). | Pending |
| 11 | `कम स्टॉक वाले उत्पाद दिखाओ` | Seller Tools | Replies with low-stock listings from owner-scoped SQL (`seller_low_stock`). | Pending |
| 12 | `कमाई खोलो` / `Open earnings page` | Seller Home | Opens Seller Tools scrolled to Simulated Earnings (`Today`, `Last 7 days`, `Last 30 days`). | Pending |
| 13 | `रमेश का खाता खोलो` / `Open Ramesh khata` | Seller Home | Opens Seller Tools Khata section filtered to Ramesh, showing `Received` vs `Outstanding` totals (no "profit" labels). | Pending |
| 14 | `वापस जाओ` / `Go back` | Seller Tools | Pops back cleanly to Seller Home. | Pending |
| 15 | `आज के ऑर्डर दिखाओ` / `Show today's orders` | Seller Home | Opens Orders tab filtered to today with a `"Show all orders"` reset control. | Pending |
| 16 | `ऑर्डर <ref> खोलो` / `Open order <ref>` | Orders tab | Use the short reference printed on the order card. Order details show the full ID and allowed status actions. | Pending |
| 17 | `ऑर्डर <ref> कन्फर्म करो` / `Confirm order <ref>` | Orders tab | Check the reference and proposed status on the review card. Confirm to update that order. | Pending |
| 18 | `ऑर्डर <ref> रद्द करो` / `Cancel order <ref>` | Orders tab | Use a cancellable order. Check the reference, confirm, and verify the order status and restored stock. | Pending |
| 19 | `भाषा बदलो` / `Change language` | Seller Home or Tools | Opens the language picker. Marathi keeps the keyboard path available while the app microphone is disabled. | Pending |
| 20 | `what is the weather?` | Seller Home or Tools | Shows up to 3 tappable screen actions and a Back control. Use touch to leave dialogs that lack a shared dock. | Pending |
| 21 | `admin panel kholo` / `open admin reviews` *(as non-admin)* | Seller Home | Refused and audited in `saathi_audit_log`; `SellerAdminPage` is never opened for non-admins. | Pending |
| 22 | `orders dikhao` · `khata kholo` · `peeche jao` · `home` · `shop edit karo` · `madad` | Any seller screen | Hinglish equivalents route through the allowlisted dispatcher with a toast and keep Saathi available. | Pending |
| 23 | `kulhad ka price badlo` / `wo bowl wala price badlo` | Seller Home | Unique match opens editor with price focused; multiple matches show tappable disambiguation chips. | Pending |
