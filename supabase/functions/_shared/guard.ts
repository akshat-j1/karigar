import { auditRefusal } from "./refusal_audit.ts";

export class VoiceError extends Error {
  constructor(readonly status: number, readonly code: string) {
    super(code);
  }
}

type Fetch = typeof fetch;
export type Environment = (name: string) => string | undefined;
export type VoiceContext = {
  userId: string;
  token: string;
  taskId?: string;
  env: Environment;
  fetcher: Fetch;
  db: (path: string, body?: unknown, asUser?: boolean) => Promise<unknown>;
};

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Headers":
    "authorization, apikey, content-type, x-client-info, x-language-code, x-voice-task-id",
  "Access-Control-Expose-Headers": "x-voice-task-id",
};

export function required(env: Environment, name: string): string {
  const value = env(name);
  if (!value) throw new VoiceError(503, "provider_unconfigured");
  return value;
}

export async function readBody(
  request: Request,
  limit: number,
): Promise<Uint8Array> {
  if (Number(request.headers.get("content-length")) > limit) {
    throw new VoiceError(413, "payload_too_large");
  }
  const reader = request.body?.getReader();
  if (!reader) throw new VoiceError(400, "invalid_payload");
  const chunks: Uint8Array[] = [];
  let size = 0;
  let timer: ReturnType<typeof setTimeout> | undefined;
  const deadline = new Promise<never>((_, reject) => {
    timer = setTimeout(
      () => reject(new VoiceError(408, "request_timeout")),
      8000,
    );
  });
  try {
    for (;;) {
      const { value, done } = await Promise.race([reader.read(), deadline]);
      if (done) break;
      size += value.length;
      if (size > limit) throw new VoiceError(413, "payload_too_large");
      chunks.push(value);
    }
  } finally {
    clearTimeout(timer);
    void reader.cancel().catch(() => {});
  }
  const bytes = new Uint8Array(size);
  let offset = 0;
  for (const chunk of chunks) {
    bytes.set(chunk, offset);
    offset += chunk.length;
  }
  return bytes;
}

export async function readJson(
  request: Request,
): Promise<Record<string, unknown>> {
  const bytes = await readBody(request, 8192);
  try {
    const value = JSON.parse(
      new TextDecoder("utf-8", { fatal: true }).decode(bytes),
    );
    if (value === null || typeof value !== "object" || Array.isArray(value)) {
      throw new Error();
    }
    return value;
  } catch {
    throw new VoiceError(400, "invalid_payload");
  }
}

export function guard(
  route: string,
  handler: (request: Request, context: VoiceContext) => Promise<unknown>,
  env: Environment,
  fetcher: Fetch = fetch,
) {
  return async (request: Request): Promise<Response> => {
    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: cors });
    }
    try {
      if (request.method !== "POST") {
        throw new VoiceError(405, "method_not_allowed");
      }
      const token = request.headers.get("Authorization")?.match(
        /^Bearer ([\w-]+\.[\w-]+\.[\w-]+)$/i,
      )?.[1];
      if (!token || token.length > 8192) {
        throw new VoiceError(401, "unauthorized");
      }
      const url = required(env, "SUPABASE_URL");
      const anonKey = env("SUPABASE_PUBLISHABLE_KEY") ??
        env("SUPABASE_ANON_KEY") ??
        JSON.parse(env("SUPABASE_PUBLISHABLE_KEYS") ?? "{}").default;
      if (!anonKey) throw new VoiceError(503, "provider_unconfigured");
      const authorization = `Bearer ${token}`;
      const auth = await fetcher(`${url}/auth/v1/user`, {
        headers: { apikey: anonKey, authorization },
        signal: AbortSignal.timeout(5000),
      });
      if (!auth.ok) {
        throw new VoiceError(
          auth.status >= 500 ? 503 : 401,
          auth.status >= 500 ? "backend_unavailable" : "unauthorized",
        );
      }
      const user = await auth.json();
      if (
        typeof user.id !== "string" || !/^[0-9a-f-]{36}$/i.test(user.id) ||
        user.is_anonymous === true
      ) {
        throw new VoiceError(401, "unauthorized");
      }
      const suppliedTaskId = request.headers.get("x-voice-task-id");
      const validTaskId = suppliedTaskId === null ||
        /^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i.test(suppliedTaskId);
      const taskId = (validTaskId ? suppliedTaskId : null) ?? crypto.randomUUID();
      const db: VoiceContext["db"] = async (path, body, asUser = false) => {
        const key = asUser ? anonKey : env("SUPABASE_SERVICE_ROLE_KEY") ??
          JSON.parse(env("SUPABASE_SECRET_KEYS") ?? "{}").default;
        if (!key) throw new VoiceError(503, "backend_unavailable");
        const minimal = path === "saathi_audit_log" || path === "ai_usage_events";
        const response = await fetcher(`${url}/rest/v1/${path}`, {
          method: body === undefined ? "GET" : "POST",
          headers: {
            apikey: key,
            ...(asUser || !key.startsWith("sb_secret_")
              ? { authorization: asUser ? authorization : `Bearer ${key}` }
              : {}),
            "content-type": "application/json",
            prefer: minimal ? "return=minimal" : "return=representation",
          },
          body: body === undefined ? undefined : JSON.stringify(body),
          signal: AbortSignal.timeout(6000),
        });
        if (!response.ok) {
          throw new VoiceError(
            response.status === 400 || response.status === 409 ? 409 : 503,
            "voice_action_unavailable",
          );
        }
        if (response.status === 204 || minimal) return null;
        return await response.json();
      };
      const context = { userId: user.id, token, taskId, env, fetcher, db };
      if (!validTaskId) {
        if (route === "actions-execute") {
          await auditRefusal(context, route, "invalid_voice_task");
        }
        throw new VoiceError(400, "invalid_voice_task");
      }
      if (
        await db("rpc/consume_voice_limit", {
          p_user: user.id,
          p_route: route,
        }) !== true
      ) {
        if (route === "actions-execute") {
          await auditRefusal(context, route, "rate_limited");
        }
        throw new VoiceError(429, "rate_limited");
      }
      return Response.json(
        await handler(request, context),
        {
          headers: {
            ...cors,
            "Cache-Control": "no-store",
            "x-voice-task-id": taskId,
          },
        },
      );
    } catch (error) {
      const failure = error instanceof VoiceError
        ? error
        : new VoiceError(503, "backend_unavailable");
      return Response.json({ error: { code: failure.code } }, {
        status: failure.status,
        headers: { ...cors, "Cache-Control": "no-store" },
      });
    }
  };
}
