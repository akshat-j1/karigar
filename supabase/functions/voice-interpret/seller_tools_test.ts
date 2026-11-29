import type { VoiceContext } from "../_shared/guard.ts";
import { interpret } from "./handler.ts";

Deno.test("Hinglish stock and khata amounts become signed proposals, never direct writes", async () => {
  const payloads: Record<string, unknown>[] = [];
  const context: VoiceContext = {
    userId: "fixture",
    token: "fixture",
    env: (name) =>
      name === "ACTION_HMAC_SECRET"
        ? "fixture-signing-value-for-tests-only"
        : undefined,
    fetcher: () => {
      throw Error("network disabled");
    },
    db: async (path, body, asUser) => {
      if (path.startsWith("seller_profiles?")) return [{ id: "shop" }];
      if (path.startsWith("products?") && asUser) {
        return [{ id: "bowl", title_en: "Bowl", title_hi: "कटोरा" }];
      }
      if (path === "rpc/seller_find_khata_receivable" && asUser) {
        return (body as { p_customer: string }).p_customer === "Ambiguous"
          ? null
          : "receivable";
      }
      if (path === "rpc/stage_voice_action") {
        const row = body as Record<string, unknown>;
        const payload = row.p_payload as Record<string, unknown>;
        if (payload.nextField) {
          if (row.p_hmac !== null) throw Error("unfinished draft signed");
        } else if (
          typeof row.p_hmac !== "string" || !/^[0-9a-f]{64}$/.test(row.p_hmac)
        ) {
          throw Error("signature missing");
        }
        payloads.push(payload);
        return true;
      }
      throw Error("write before confirmation");
    },
  };
  const turn = (transcript: string) =>
    interpret(
      new Request("https://fixture.example.test", {
        method: "POST",
        body: JSON.stringify({ scope: "seller", transcript }),
      }),
      context,
    );
  const stock = await turn("stock 10 कर दो");
  const receivable = await turn(
    "record receivable\ncustomer: Sample\namount: do sau",
  );
  const paid = await turn(
    "record payment\ncustomer: Sample\namount: पच्चीस रुपये",
  );
  const ambiguous = await turn(
    "record payment\ncustomer: Ambiguous\namount: 25",
  );
  if (
    stock.kind !== "confirmation" || stock.slots?.quantity !== 10 ||
    payloads[0].productId !== "bowl" || "productId" in (stock.slots ?? {}) ||
    receivable.kind !== "confirmation" || receivable.slots?.amount !== 200 ||
    paid.kind !== "confirmation" || paid.slots?.amount !== 25 ||
    payloads[2].khataId !== "receivable" || "khataId" in (paid.slots ?? {}) ||
    ambiguous.kind !== "clarify" || ambiguous.field !== "customer" ||
    "khataId" in payloads[3]
  ) {
    throw Error("incorrect business proposal");
  }
});

Deno.test("price proposals bind a unique seller listing and use the spoken amount", async () => {
  let payload: Record<string, unknown> | undefined;
  let titles = [{ id: "bowl", title_en: "Bowl", title_hi: "कटोरा" }];
  const context: VoiceContext = {
    userId: "seller",
    token: "fixture",
    env: (name) =>
      name === "ACTION_HMAC_SECRET"
        ? "offline-test-signing-value-for-fixtures"
        : undefined,
    fetcher: () => {
      throw Error("unexpected provider");
    },
    db: async (path, body) => {
      if (path.startsWith("seller_profiles?")) return [{ id: "shop" }];
      if (path.startsWith("products?shop_id=eq.shop&")) return titles;
      if (path === "rpc/stage_voice_action") {
        payload = (body as { p_payload: Record<string, unknown> }).p_payload;
        return true;
      }
      throw Error("unexpected database call");
    },
  };
  const turn = (transcript: string) =>
    interpret(
      new Request("https://fixture.example.test", {
        method: "POST",
        body: JSON.stringify({ scope: "seller", transcript }),
      }),
      context,
    );
  const result = await turn("कटोरा का भाव दो सौ पचास कर दो");
  if (
    result.kind !== "confirmation" || payload?.productId !== "bowl" ||
    payload?.price !== 250
  ) {
    throw Error("price did not stage with the bound listing and spoken amount");
  }
  titles = [
    { id: "blue", title_en: "Green bowl", title_hi: "नीला कटोरा" },
    { id: "pottery", title_en: "Pottery bowl", title_hi: "मिट्टी का कटोरा" },
  ];
  for (
    const [command, expected] of [
      ["नीला कटोरा की कीमत 300 कर दो", "blue"],
      ["change price of green bowl to 300", "blue"],
      ["change price of pottery bowl to 300", "pottery"],
      ["product: Green bowl\nprice: 300", "blue"],
    ]
  ) {
    const priced = await turn(command);
    if (
      priced.intent !== "updateProductPrice" ||
      priced.kind !== "confirmation" ||
      (payload as Record<string, unknown> | undefined)?.productId !== expected
    ) {
      throw Error("product name keywords overrode the explicit price action");
    }
  }
  titles = [{ id: "bowl", title_en: "Bowl", title_hi: "कटोरा" }];
  const invalid = await turn("product: Bowl\nprice: 0");
  if (invalid.kind !== "clarify" || invalid.field !== "price") {
    throw Error("accepted zero");
  }
  titles = [...titles, { ...titles[0], id: "duplicate" }];
  const duplicate = await turn("product: Bowl\nprice: 300");
  if (duplicate.kind !== "clarify" || duplicate.field !== "product") {
    throw Error("accepted an ambiguous listing");
  }
});
