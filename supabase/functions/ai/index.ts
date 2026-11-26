// HapagPlan AI: plans a week or answers a chat message with Google Gemini,
// using only the recipes the app sends. Allergens are filtered here and
// again in the app; nothing the model says about cost is trusted.
//
// Secrets (Dashboard → Edge Functions → Secrets):
//   GEMINI_API_KEY  required
//   GEMINI_MODEL    optional, defaults to DEFAULT_MODEL
//
// JWT verification is on (the default), so only signed-in users can call it.

import {
  type AiRequest,
  BadRequest,
  chatSchema,
  chatSystemInstruction,
  checkChat,
  checkPicks,
  outputText,
  parseRequest,
  planPrompt,
  planSchema,
  planSystemInstruction,
  safeRecipes,
} from "./logic.ts";

const DEFAULT_MODEL = "gemini-3.5-flash-lite";
const GEMINI_URL = "https://generativelanguage.googleapis.com/v1beta/interactions";
const MAX_BODY_BYTES = 100_000;
const TIMEOUT_MS = 25_000;

class Upstream extends Error {
  constructor(readonly status: number, message: string) {
    super(message);
  }
}

function json(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

async function callGemini(
  apiKey: string,
  model: string,
  systemInstruction: string,
  input: unknown,
  schema: unknown,
): Promise<unknown> {
  const res = await fetch(GEMINI_URL, {
    method: "POST",
    headers: {
      "x-goog-api-key": apiKey,
      "Content-Type": "application/json",
      "Api-Revision": "2026-05-20",
    },
    body: JSON.stringify({
      model,
      system_instruction: systemInstruction,
      input,
      response_format: {
        type: "text",
        mime_type: "application/json",
        schema,
      },
      generation_config: { max_output_tokens: 4096 },
      // Don't keep the request on Google's side.
      store: false,
    }),
    signal: AbortSignal.timeout(TIMEOUT_MS),
  });
  if (!res.ok) {
    const detail = (await res.text()).slice(0, 500);
    console.error(`Gemini ${res.status}: ${detail}`);
    throw new Upstream(res.status, "gemini_error");
  }
  const text = outputText(await res.json());
  if (!text) throw new Upstream(502, "empty_reply");
  try {
    return JSON.parse(text);
  } catch {
    throw new Upstream(502, "bad_json");
  }
}

async function handle(req: AiRequest, apiKey: string, model: string) {
  const safe = safeRecipes(req.recipes, req.allergens);

  if (req.task === "plan_week") {
    if (safe.length === 0) return { picks: [] };
    const raw = await callGemini(
      apiKey,
      model,
      planSystemInstruction(),
      planPrompt(req, safe),
      planSchema(req, safe),
    );
    return { picks: checkPicks(raw, req, safe) };
  }

  const input = [
    ...req.history.map((t) => ({
      type: t.role === "user" ? "user_input" : "model_output",
      content: [{ type: "text", text: t.text }],
    })),
    { type: "user_input", content: [{ type: "text", text: req.message }] },
  ];
  const raw = await callGemini(
    apiKey,
    model,
    chatSystemInstruction(req, safe),
    input,
    chatSchema(safe),
  );
  const reply = checkChat(raw, safe);
  if (!reply.text) throw new Upstream(502, "empty_reply");
  return reply;
}

Deno.serve(async (request) => {
  if (request.method !== "POST") return json(405, { error: "method_not_allowed" });

  const apiKey = Deno.env.get("GEMINI_API_KEY");
  if (!apiKey) return json(503, { error: "not_configured" });
  const model = Deno.env.get("GEMINI_MODEL") || DEFAULT_MODEL;

  const raw = await request.text();
  if (raw.length > MAX_BODY_BYTES) return json(413, { error: "too_large" });

  try {
    const body = parseRequest(JSON.parse(raw));
    return json(200, await handle(body, apiKey, model));
  } catch (e) {
    if (e instanceof SyntaxError) return json(400, { error: "bad_json" });
    if (e instanceof BadRequest) return json(400, { error: e.message });
    if (e instanceof Upstream) {
      return json(e.status === 429 ? 429 : 502, {
        error: e.status === 429 ? "quota" : e.message,
      });
    }
    console.error(e);
    return json(502, { error: "upstream" });
  }
});
