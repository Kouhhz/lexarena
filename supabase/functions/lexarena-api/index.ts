import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

type JsonBody = Record<string, unknown>;

const supabaseUrl = Deno.env.get("SUPABASE_URL");
const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
if (!supabaseUrl || !serviceRoleKey) {
  throw new Error("Missing Supabase server environment variables.");
}

const admin = createClient(supabaseUrl, serviceRoleKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});
const allowedOrigins = (Deno.env.get("LEXARENA_ALLOWED_ORIGINS") || "https://kouhhz.github.io")
  .split(",")
  .map((origin) => origin.trim())
  .filter(Boolean);
const allowFileOrigin = Deno.env.get("LEXARENA_ALLOW_FILE_ORIGIN") === "true";

function isAllowedOrigin(origin: string): boolean {
  return allowedOrigins.includes(origin) || (origin === "null" && allowFileOrigin);
}

function corsHeaders(origin: string): Headers {
  const headers = new Headers();
  if (origin && isAllowedOrigin(origin)) {
    headers.set("access-control-allow-origin", origin);
    headers.set("access-control-allow-headers", "authorization, apikey, content-type");
    headers.set("access-control-allow-methods", "POST, OPTIONS");
    headers.set("vary", "Origin");
  }
  return headers;
}

function response(
  body: JsonBody,
  status: number,
  origin: string,
): Response {
  const headers = corsHeaders(origin);
  headers.set("content-type", "application/json; charset=utf-8");
  return new Response(JSON.stringify(body), { status, headers });
}

function errorStatus(code: unknown): number {
  if (code === "username_invalid" || code === "password_invalid" || code === "state_invalid" || code === "request_invalid") return 400;
  if (code === "username_taken") return 409;
  if (code === "rate_limited") return 429;
  if (code === "invalid_credentials" || code === "session_invalid") return 401;
  return 400;
}

async function callRpc(name: string, args: JsonBody = {}): Promise<unknown> {
  const { data, error } = await admin.rpc(name, args);
  if (error) {
    console.error(`RPC ${name} failed:`, error.message);
    throw new Error("No pudimos conectar con el servidor. Inténtalo otra vez.");
  }
  return data;
}

function objectResult(data: unknown): JsonBody {
  if (!data || typeof data !== "object" || Array.isArray(data)) {
    throw new Error("El servidor respondió de una forma inesperada.");
  }
  return data as JsonBody;
}

async function clientHash(request: Request): Promise<string> {
  const forwardedFor = request.headers.get("x-forwarded-for")?.split(",")[0].trim();
  const address = request.headers.get("cf-connecting-ip") || forwardedFor || "unknown";
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(serviceRoleKey),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(address));
  return Array.from(new Uint8Array(signature), (byte) => byte.toString(16).padStart(2, "0")).join("");
}

Deno.serve(async (request: Request): Promise<Response> => {
  const origin = request.headers.get("origin") || "";
  if (origin && !isAllowedOrigin(origin)) {
    return response({ ok: false, message: "Esta página no está autorizada para usar el servicio." }, 403, "");
  }
  if (request.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: corsHeaders(origin) });
  }
  if (request.method !== "POST") {
    return response({ ok: false, message: "Usa una solicitud válida." }, 405, origin);
  }
  if (Number(request.headers.get("content-length") || "0") > 65536) {
    return response({ ok: false, message: "La solicitud es demasiado grande." }, 413, origin);
  }

  let body: JsonBody;
  try {
    const raw = await request.text();
    if (new TextEncoder().encode(raw).byteLength > 65536) {
      return response({ ok: false, message: "La solicitud es demasiado grande." }, 413, origin);
    }
    const parsed: unknown = JSON.parse(raw);
    if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
      return response({ ok: false, message: "Revisa los datos e inténtalo otra vez." }, 400, origin);
    }
    body = parsed as JsonBody;
  } catch {
    return response({ ok: false, message: "No pudimos leer los datos. Inténtalo otra vez." }, 400, origin);
  }

  try {
    let result: JsonBody;
    switch (body.action) {
      case "register":
      case "login": {
        if (typeof body.username !== "string" || typeof body.password !== "string") {
          return response({ ok: false, message: "Escribe tu usuario y contraseña." }, 400, origin);
        }
        if (body.username.length > 40 || body.password.length > 128) {
          return response({ ok: false, message: "Revisa el largo de tu usuario y contraseña." }, 400, origin);
        }
        const rpcArgs: JsonBody = { p_username: body.username, p_password: body.password };
        rpcArgs.p_client_hash = await clientHash(request);
        result = objectResult(await callRpc(
          body.action === "register" ? "lexarena_register" : "lexarena_login",
          rpcArgs,
        ));
        break;
      }
      case "load":
      case "logout": {
        if (typeof body.token !== "string" || !/^[a-f0-9]{64}$/.test(body.token)) {
          return response({ ok: false, code: "session_invalid", message: "Vuelve a entrar para continuar." }, 401, origin);
        }
        result = objectResult(await callRpc(
          body.action === "load" ? "lexarena_get_account" : "lexarena_logout",
          { p_token: body.token },
        ));
        break;
      }
      case "save": {
        if (typeof body.token !== "string" || !/^[a-f0-9]{64}$/.test(body.token)) {
          return response({ ok: false, code: "session_invalid", message: "Vuelve a entrar para continuar." }, 401, origin);
        }
        if (!body.state || typeof body.state !== "object" || Array.isArray(body.state)) {
          return response({ ok: false, code: "state_invalid", message: "No pudimos guardar este avance." }, 400, origin);
        }
        result = objectResult(await callRpc("lexarena_save_state", {
          p_token: body.token,
          p_state: body.state as JsonBody,
        }));
        break;
      }
      case "leaderboard": {
        const leaderboard = await callRpc("lexarena_get_leaderboard");
        if (!Array.isArray(leaderboard)) {
          throw new Error("La tabla de posiciones llegó incompleta.");
        }
        return response({ ok: true, leaderboard }, 200, origin);
      }
      default:
        return response({ ok: false, message: "No encontramos esa acción." }, 400, origin);
    }

    return response(result, result.ok === false ? errorStatus(result.code) : 200, origin);
  } catch (error) {
    console.error("LexArena API request failed:", error);
    const message = error instanceof Error ? error.message : "No pudimos completar la solicitud.";
    return response({ ok: false, message }, 500, origin);
  }
});
