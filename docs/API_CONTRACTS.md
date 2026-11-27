# Starter contracts

The starter runs without an HTTP API.

- `MarketStore` owns the selected experience, language, saved listings, and demo orders. `checkout(Product)` saves one order at the selected seed price.
- `ordersOn(DateTime)` returns only the demo shop's orders on the device's local calendar day.
- `openVoice` returns transcript text only after the user selects Continue. Android's speech service may need internet, microphone access and a configured language. Typed text uses the same command handlers.
- `sellerIntent` resolves supported order questions into an allowlist. Unknown requests show guidance.
- A future checkout API should load price and owner server-side, check stock and approval, then save the order and stock update in a single transaction.
