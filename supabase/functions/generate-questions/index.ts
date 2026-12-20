const subjects = ["Civil", "Penal", "Constitucional", "Administrativo"];
const headers = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
};
const reply = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), { status, headers });

const schema = {
  type: "object",
  properties: {
    questions: {
      type: "array", minItems: 5, maxItems: 5,
      items: {
        type: "object",
        properties: {
          subject: { type: "string", enum: subjects },
          prompt: { type: "string" },
          options: { type: "array", items: { type: "string" }, minItems: 4, maxItems: 4 },
          correctIndex: { type: "integer", minimum: 0, maximum: 3 },
          explanation: { type: "string" },
          reference: { type: "string" },
        },
        required: ["subject", "prompt", "options", "correctIndex", "explanation", "reference"],
        additionalProperties: false,
      },
    },
  },
  required: ["questions"], additionalProperties: false,
};

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response(null, { headers });
  if (req.method !== "POST") return reply(405, { error: "Usa POST." });
  const apiKey = Deno.env.get("OPENROUTER_API_KEY");
  const url = Deno.env.get("SUPABASE_URL");
  const anon = Deno.env.get("SUPABASE_ANON_KEY");
  if (!apiKey || !url || !anon) return reply(503, { error: "La generación todavía no está configurada." });
  let input: { token?: unknown; subject?: unknown; topic?: unknown; recent?: unknown };
  try { input = await req.json(); } catch { return reply(400, { error: "Solicitud inválida." }); }
  if (!input || typeof input.token !== "string" || !/^[a-f0-9]{64}$/.test(input.token))
    return reply(401, { error: "Inicia sesión para generar una ronda." });
  try {
    const account = await fetch(url + "/rest/v1/rpc/lexarena_get_account", {
      method: "POST",
      headers: { apikey: anon, Authorization: "Bearer " + anon, "Content-Type": "application/json" },
      body: JSON.stringify({ p_token: input.token }),
      signal: AbortSignal.timeout(10000),
    });
    const session = await account.json();
    if (!account.ok || !session.ok || !session.user?.id)
      return reply(401, { error: "Tu sesión terminó. Vuelve a entrar." });
    const subject = typeof input.subject === "string" && subjects.includes(input.subject) ? input.subject : "Mixta";
    const topic = typeof input.topic === "string" ? input.topic.slice(0, 100) : "";
    const recent = Array.isArray(input.recent)
      ? input.recent.filter((s): s is string => typeof s === "string").slice(-30).map(s => s.slice(0, 300)) : [];
    const result = await fetch("https://openrouter.ai/api/v1/chat/completions", {
      method: "POST",
      headers: { Authorization: "Bearer " + apiKey, "Content-Type": "application/json" },
      body: JSON.stringify({
        model: Deno.env.get("OPENROUTER_MODEL") || "openai/gpt-4.1-mini",
        provider: { require_parameters: true },
        temperature: 0.8, max_tokens: 2200,
        response_format: { type: "json_schema", json_schema: { name: "lexarena_questions", strict: true, schema } },
        messages: [
          { role: "system", content: "Eres docente de derecho boliviano. Escribe cinco preguntas de opción múltiple en español para estudiar. Alterna preguntas conceptuales y pequeños casos. Cada pregunta tiene una sola respuesta correcta y tres distractores plausibles. Explica la respuesta y cita una norma o fuente concreta solo si la conoces con certeza. Si no puedes precisar la fuente, indica que debe verificarse. Evita repetir las preguntas recientes. No inventes artículos. En una ronda mixta distribuye las cuatro materias." },
          { role: "user", content: JSON.stringify({ materia: subject, tema: topic, preguntasRecientes: recent }) },
        ],
      }),
      signal: AbortSignal.timeout(45000),
    });
    if (!result.ok) return reply(502, { error: "OpenRouter no pudo preparar la ronda. Inténtalo más tarde." });
    const response = await result.json();
    const parsed = JSON.parse(response.choices?.[0]?.message?.content || "{}");
    const clean = (s: unknown, max: number) => typeof s === "string" ? s.trim().slice(0, max) : "";
    const normalize = (s: string) => s.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/\s+/g, " ").trim();
    const seen = new Set(recent.map(normalize));
    const questions = [];
    for (const q of Array.isArray(parsed.questions) ? parsed.questions : []) {
      const prompt = clean(q.prompt, 500), explanation = clean(q.explanation, 700), reference = clean(q.reference, 200);
      const options = Array.isArray(q.options) ? q.options.map((s: unknown) => clean(s, 400)) : [];
      if (!subjects.includes(q.subject) || (subject !== "Mixta" && q.subject !== subject) ||
          !prompt || !explanation || !reference || options.length !== 4 ||
          options.some((s: string) => !s) || new Set(options.map(normalize)).size !== 4 ||
          !Number.isInteger(q.correctIndex) || q.correctIndex < 0 || q.correctIndex > 3 ||
          seen.has(normalize(prompt))) continue;
      seen.add(normalize(prompt));
      questions.push({ subject: q.subject, prompt, options, correctIndex: q.correctIndex, explanation, reference });
    }
    if (questions.length < 3) return reply(502, { error: "La ronda salió incompleta o repetida. Prueba otra vez." });
    return reply(200, { questions });
  } catch {
    return reply(502, { error: "No pudimos generar la ronda. Inténtalo más tarde." });
  }
});
