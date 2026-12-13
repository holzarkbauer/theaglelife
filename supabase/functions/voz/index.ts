// Supabase Edge Function «voz»: convierte texto en audio con tu voz clonada de ElevenLabs.
// Secretos (Edge Functions → Secrets): ELEVENLABS_API_KEY y ELEVENLABS_VOICE_ID. Nunca en el navegador.
// Cada audio se genera UNA sola vez y se guarda en el bucket privado «voz»; las siguientes veces se reutiliza (no se vuelve a pagar).
import { createClient } from "npm:@supabase/supabase-js@2";

const MAX_CHARS = 2500;
const DAILY_NEW = 400; // audios NUEVOS por usuario al día (freno de gasto)
const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (b: unknown, s = 200) => new Response(JSON.stringify(b), { status: s, headers: { ...cors, "Content-Type": "application/json" } });
const newCount = new Map<string, { d: string; n: number }>();

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Método no permitido." }, 405);
  try {
    const url = Deno.env.get("SUPABASE_URL")!;
    const auth = req.headers.get("Authorization") ?? "";
    const sb = createClient(url, Deno.env.get("SUPABASE_ANON_KEY")!, { global: { headers: { Authorization: auth } } });
    const { data: u } = await sb.auth.getUser(auth.replace(/^Bearer\s+/i, ""));
    if (!u?.user) return json({ error: "Inicia sesión para escuchar con la voz del narrador." }, 401);
    const key = Deno.env.get("ELEVENLABS_API_KEY"), voice = Deno.env.get("ELEVENLABS_VOICE_ID");
    if (!key || !voice) return json({ error: "Falta configurar ELEVENLABS_API_KEY y ELEVENLABS_VOICE_ID en Supabase → Edge Functions → Secrets.", code: "no_voice" }, 503);
    const body: any = await req.json();
    const text = String(body?.text ?? "").replace(/\s+/g, " ").trim().slice(0, MAX_CHARS);
    if (!text) return json({ error: "Texto vacío." }, 400);
    const admin = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
    // La voz clonada solo para suscriptores (plan 1 o más) o administradores
    const { data: tierData } = await admin.rpc("tier_of", { uid: u.user.id });
    const { data: isAdm } = await sb.rpc("is_admin").then((r) => r, () => ({ data: false }));
    if ((Number(tierData) || 0) < 1 && !isAdm) return json({ error: "La voz del narrador está disponible con un plan activo.", code: "needs_plan" }, 402);
    const hash = Array.from(new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(voice + "|" + text)))).map((b) => b.toString(16).padStart(2, "0")).join("");
    const path = voice + "/" + hash + ".mp3";
    const signed = async () => (await admin.storage.from("voz").createSignedUrl(path, 60 * 60 * 24 * 7)).data?.signedUrl;
    const { data: list } = await admin.storage.from("voz").list(voice, { search: hash + ".mp3", limit: 1 });
    if (list && list.length) return json({ url: await signed(), cached: true });
    // Contador diario en la base de datos (compartido entre servidores)
    const { data: nNew, error: eN } = await admin.rpc("bump_voice_usage", { uid: u.user.id });
    if (eN) {
      const today = new Date().toISOString().slice(0, 10), c = newCount.get(u.user.id);
      if (c && c.d === today && c.n >= DAILY_NEW) return json({ error: "Llegaste al límite de audios nuevos por hoy." }, 429);
      newCount.set(u.user.id, { d: today, n: c && c.d === today ? c.n + 1 : 1 });
    } else if (Number(nNew) > DAILY_NEW) return json({ error: "Llegaste al límite de audios nuevos por hoy." }, 429);
    const r = await fetch("https://api.elevenlabs.io/v1/text-to-speech/" + voice + "?output_format=mp3_44100_64", {
      method: "POST", headers: { "xi-api-key": key, "Content-Type": "application/json", accept: "audio/mpeg" },
      body: JSON.stringify({ text, model_id: "eleven_multilingual_v2", voice_settings: { stability: 0.5, similarity_boost: 0.8 } }),
    });
    if (!r.ok) {
      const t = await r.text();
      const why = r.status === 401 ? "La llave ELEVENLABS_API_KEY no es válida." : /quota|credit|limit/i.test(t) ? "Tu cuenta de ElevenLabs no tiene caracteres disponibles este mes." : "ElevenLabs: error " + r.status;
      return json({ error: why }, 502);
    }
    const audio = new Uint8Array(await r.arrayBuffer());
    const up = await admin.storage.from("voz").upload(path, audio, { contentType: "audio/mpeg", upsert: true });
    if (up.error) return json({ error: "No se pudo guardar el audio: " + up.error.message }, 500);
    return json({ url: await signed(), cached: false });
  } catch (e) {
    return json({ error: String((e as Error)?.message ?? e) }, 500);
  }
});
