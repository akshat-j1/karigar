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
| 16 | `ऑर्डर 1 खोलो` / `Open order 1` | Orders tab | Opens Order Details dialog for order 1 with valid next status buttons. | Pending |
| 17 | `ऑर्डर 1 कन्फर्म करो` / `Confirm order 1` | Orders tab | Stages confirmation card (`Review voice action`) → on confirm, calls `seller_transition_order` and updates status. | Pending |
| 18 | `ऑर्डर 1 रद्द करो` / `Cancel order 1` | Orders tab | Stages confirmation card → on confirm, cancels order and restores product stock. | Pending |
| 19 | `भाषा बदलो` / `Change language` | Any seller screen | Opens language picker (`English`, `हिन्दी`, `मराठी`). In Marathi, mic disables cleanly while typed/Wispr Flow path stays active. | Pending |
| 20 | `what is the weather?` | Any seller screen | Shows friendly `"I can’t do that yet..."` sheet with tappable screen actions and `"Go back"` (no dead end). | Pending |
| 21 | `open admin reviews` *(as non-admin)* | Seller Home | Refused / routed to safe help options; `SellerAdminPage` is never opened for non-admins. | Pending |
