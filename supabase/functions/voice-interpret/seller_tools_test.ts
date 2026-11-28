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
      if (path === "rpc/stage_voice_action") {
        const row = body as Record<string, unknown>;
        if (
          typeof row.p_hmac !== "string" || !/^[0-9a-f]{64}$/.test(row.p_hmac)
        ) throw Error("signature missing");
        payloads.push(row.p_payload as Record<string, unknown>);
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
  if (
    stock.kind !== "confirmation" || stock.slots?.quantity !== 10 ||
    payloads[0].productId !== "bowl" || "productId" in (stock.slots ?? {}) ||
    receivable.kind !== "confirmation" || receivable.slots?.amount !== 200 ||
    paid.kind !== "confirmation" || paid.slots?.amount !== 25
  ) {
    throw Error("incorrect business proposal");
  }
});
