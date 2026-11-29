# Saathi Capability Gap Spec

Saathi is the seller-only conversational assistant. It preserves the existing voice pipeline and never bypasses confirmation or SQL ownership checks.

| Capability | Typed path | Voice path | State |
| --- | --- | --- | --- |
| Create/edit shop and listing | Existing Seller Studio forms | Confirmed slot-filling, corrections and cancellation. Shop-name edits respect the verification lock. | Partial |
| Update price/stock | Seller tools and editor | Signed proposal → single-use confirmation | Implemented locally |
| Order/sales/money | Seller tools | SQL owner-scoped read RPCs | Added for monthly/today/low/top/money |
| Khata | Seller Studio tools | Confirmed receivable/payment | Existing |
| Product disambiguation | Listing selection | Ask when no or multiple exact matches | Partial |
| Refused actions | Localized explanation | Server permission dispatch | Implemented locally |

Sales means order item revenue, not profit. Received means paid khata; outstanding means unpaid khata. Every write requires confirmation, a raw-transcript guardrail and audit visibility.
