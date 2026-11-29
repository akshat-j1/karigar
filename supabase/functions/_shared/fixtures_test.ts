import {
  fallbackIntent,
  isConversationCancel,
  spokenNumbers,
} from "./intents.ts";

function fixtures<T>(name: string): T {
  return JSON.parse(
    Deno.readTextFileSync(new URL(`./fixtures/${name}.json`, import.meta.url)),
  );
}

Deno.test("110 Saathi utterances reproduce their intent labels", () => {
  const cases = fixtures<{ text: string; expected_intent: string }[]>(
    "saathi_utterances",
  );
  if (cases.length !== 110) throw Error(`historical fixture count changed: ${cases.length}`);
  const misses = cases.filter(({ text, expected_intent }) =>
    fallbackIntent(text) !== expected_intent
  );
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
