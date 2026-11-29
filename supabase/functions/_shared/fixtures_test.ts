import {
  fallbackDestination,
  fallbackIntent,
  fallbackOrderTransition,
  isConversationCancel,
  spokenNumbers,
} from "./intents.ts";

function fixtures<T>(name: string): T {
  return JSON.parse(
    Deno.readTextFileSync(new URL(`./fixtures/${name}.json`, import.meta.url)),
  );
}

Deno.test("110 Saathi utterances reproduce their intent labels", () => {
  const cases = fixtures<{
    text: string;
    expected_intent: string;
    expected_slots?: Record<string, unknown>;
  }[]>(
    "saathi_utterances",
  );
  if (cases.length !== 110) throw Error(`historical fixture count changed: ${cases.length}`);
  const misses = cases.filter(({ text, expected_intent, expected_slots }) => {
    if (fallbackIntent(text) !== expected_intent) return true;
    if (expected_intent === "navigate" && expected_slots) {
      const nav = fallbackDestination(text);
      if (!nav || nav.destination !== expected_slots.destination) return true;
      if (expected_slots.product && nav.product !== expected_slots.product) return true;
      if (expected_slots.orderRef && nav.orderRef !== expected_slots.orderRef) return true;
      if (expected_slots.customer && nav.customer !== expected_slots.customer) return true;
      if (expected_slots.period && nav.period !== expected_slots.period) return true;
    }
    if (expected_intent === "transitionOrder" && expected_slots) {
      const tr = fallbackOrderTransition(text);
      if (
        !tr ||
        (expected_slots.orderRef && tr.orderRef !== expected_slots.orderRef) ||
        (expected_slots.nextStatus && tr.nextStatus !== expected_slots.nextStatus)
      ) {
        return true;
      }
    }
    return false;
  });
  if (misses.length) throw Error(misses.map(({ text }) => text).join("\n"));
  console.log(`${cases.length}/${cases.length} intent labels`);
});

Deno.test("20 held-out Saathi utterances exercise noisy phrasing, numbers and cancellation", () => {
  const cases = fixtures<
    { text: string; intent: string; numbers?: number[]; cancel?: boolean }[]
  >("saathi_holdout");
  if (cases.length !== 20) throw Error("holdout count changed");
  const misses = cases.filter(({ text, intent, numbers, cancel }) =>
    fallbackIntent(text) !== intent ||
    (numbers !== undefined &&
      spokenNumbers(text).join(",") !== numbers.join(",")) ||
    (cancel !== undefined && isConversationCancel(text) !== cancel)
  );
  console.log(
    `${cases.length - misses.length}/${cases.length} held-out matches`,
  );
  for (const entry of misses) console.log(`Miss: ${entry.text}`);
  if (misses.length > 2) throw Error("held-out result below 90%");
});

Deno.test("20 new audit utterances preserve write and navigation intent boundaries", () => {
  const cases = fixtures<{
    text: string;
    intent: string;
    destination?: string;
    numbers?: number[];
    cancel?: boolean;
  }[]>("saathi_audit_holdout");
  if (cases.length !== 20) throw Error("audit holdout count changed");
  const misses = cases.filter(({ text, intent, destination, numbers, cancel }) =>
    fallbackIntent(text) !== intent ||
    (destination !== undefined &&
      fallbackDestination(text)?.destination !== destination) ||
    (numbers !== undefined && spokenNumbers(text).join() !== numbers.join()) ||
    (cancel !== undefined && isConversationCancel(text) !== cancel)
  );
  console.log(`${cases.length - misses.length}/${cases.length} audit matches`);
  if (misses.length) throw Error(misses.map(({ text }) => text).join("\n"));
});
