import { guard, readBody } from "./guard.ts";

Deno.test("auth precedes rate limiting and oversize bodies never reach a vendor", async () => {
  const calls: string[] = [];
  const handler = guard(
    "voice-transcribe",
    async (req) => ({ length: (await readBody(req, 3)).length }),
    (name) =>
      ({
        SUPABASE_URL: "https://project.example.test",
        SUPABASE_ANON_KEY: "fixture",
        SUPABASE_SERVICE_ROLE_KEY: "fixture",
      })[name],
    async (input) => {
      const path = new URL(String(input)).pathname;
      calls.push(path);
      return Response.json(
        path.endsWith("/user")
          ? { id: "00000000-0000-0000-0000-000000000001" }
          : true,
      );
    },
  );
  const request = (body: string, token?: string) =>
    new Request("https://example.test", {
      method: "POST",
      body,
      headers: token ? { authorization: `Bearer ${token}` } : {},
    });
  if ((await handler(request("hello"))).status !== 401 || calls.length !== 0) {
    throw Error("missing auth");
  }
  if ((await handler(request("hello", "mock.jwt.value"))).status !== 413) {
    throw Error("missing size guard");
  }
  if (calls.join(",") !== "/auth/v1/user,/rest/v1/rpc/consume_voice_limit") {
    throw Error("guard order");
  }
});

Deno.test("voice task correlation accepts a UUID and rejects malformed IDs", async () => {
  const task = "11000000-0000-0000-0000-000000000001";
  const guarded = guard(
    "voice-speak",
    async (_request, { taskId }) => ({ taskId }),
    (name) =>
      ({
        SUPABASE_URL: "https://project.example.test",
        SUPABASE_ANON_KEY: "fixture",
        SUPABASE_SERVICE_ROLE_KEY: "fixture",
      })[name],
    async (input) =>
      Response.json(
        String(input).endsWith("/user") ? { id: task } : true,
      ),
  );
  const request = (taskId: string) =>
    new Request("https://fixture.example.test", {
      method: "POST",
      headers: {
        authorization: "Bearer mock.jwt.value",
        "x-voice-task-id": taskId,
      },
    });
  const result = await guarded(request(task));
  if (
    result.headers.get("x-voice-task-id") !== task ||
    (await result.json()).taskId !== task ||
    (await guarded(request("garbage"))).status !== 400 ||
    (await guarded(request(""))).status !== 400
  ) {
    throw Error("invalid voice task correlation");
  }
});
