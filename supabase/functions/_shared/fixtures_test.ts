import { fallbackIntent, isConversationCancel } from "./intents.ts";

Deno.test("Saathi 70-utterance deterministic fixture eval", () => {
  const fixtures = JSON.parse(
    Deno.readTextFileSync(
      new URL("./fixtures/saathi_utterances.json", import.meta.url),
    ),
  ) as Array<{
    text: string;
    context: string;
    expected_intent: string;
    expected_slots: Record<string, string | number>;
  }>;
  if (fixtures.length < 60) throw Error("fixture set must contain at least 60 utterances");
  const misses: string[] = [];
  for (const fixture of fixtures) {
    const actual = fallbackIntent(fixture.text);
    if (String(actual) !== fixture.expected_intent) {
      misses.push(`${fixture.text}: ${String(actual)} != ${fixture.expected_intent}`);
    }
  }
  const cancelFixtures = [
    "रहने दो",
    "cancel",
    "nevermind",
  ];
  for (const text of cancelFixtures) {
    if (!isConversationCancel(text)) misses.push(`cancel missed: ${text}`);
  }
  if (misses.length) {
    throw Error(`fixture misses (${misses.length}/${fixtures.length}):\n${misses.join("\n")}`);
  }
});
