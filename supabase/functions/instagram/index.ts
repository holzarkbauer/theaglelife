// Supabase Edge Function «instagram»: trae tus seguidores reales de Instagram para el tablero.
// Usa la «API de Instagram con inicio de sesión de Instagram» (cuentas Profesionales: Empresa o Creador).
// El token de acceso se guarda en la tabla privada public.ig_links (solo el servidor la lee) y se renueva solo cada ~50 días.
import { createClient } from "npm:@supabase/supabase-js@2";

const GV = Deno.env.get("IG_GRAPH_VERSION") ?? "v22.0";
const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (b: unknown, s = 200) => new Response(JSON.stringify(b), { status: s, headers: { ...cors, "Content-Type": "application/json" } });

async function me(token: string) {
  const r = await fetch(`https://graph.instagram.com/${GV}/me?fields=user_id,username,followers_count,media_count&access_token=${encodeURIComponent(token)}`);
  const j: any = await r.json().catch(() => ({}));
  if (!r.ok || j.error) throw new Error(j?.error?.message || `Instagram respondió ${r.status}`);
  return j as { user_id?: string; username?: string; followers_count?: number; media_count?: number };
}
async function refresh(token: string) {
  const r = await fetch(`https://graph.instagram.com/refresh_access_token?grant_type=ig_refresh_token&access_token=${encodeURIComponent(token)}`);
  const j: any = await r.json().catch(() => ({}));
  if (!r.ok || !j.access_token) throw new Error(j?.error?.message || "No se pudo renovar el token");
  return j.access_token as string;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Método no permitido." }, 405);
  try {
    const url = Deno.env.get("SUPABASE_URL")!;
    const auth = req.headers.get("Authorization") ?? "";
    const sb = createClient(url, Deno.env.get("SUPABASE_ANON_KEY")!, { global: { headers: { Authorization: auth } } });
    const { data: u } = await sb.auth.getUser(auth.replace(/^Bearer\s+/i, ""));
    if (!u?.user) return json({ error: "Inicia sesión para conectar Instagram." }, 401);
    const admin = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
    const body: any = await req.json().catch(() => ({}));
    const action = String(body?.action || "sync");

    if (action === "connect") {
      const token = String(body?.token || "").trim();
      if (token.length < 40) return json({ error: "Ese token no parece válido. Cópialo completo desde Meta for Developers." }, 400);
      let t = token;
      try { t = await refresh(token); } catch { /* un token de corta duración no se renueva: se usa tal cual */ }
      const info = await me(t);
      const { error } = await admin.from("ig_links").upsert({ user_id: u.user.id, token: t, username: info.username ?? null, refreshed_at: new Date().toISOString() });
      if (error) throw error;
      return json({ ok: true, username: info.username, followers: info.followers_count ?? null });
    }

    if (action === "disconnect") {
      await admin.from("ig_links").delete().eq("user_id", u.user.id);
      return json({ ok: true });
    }

    const { data: link } = await admin.from("ig_links").select("token,username,refreshed_at").eq("user_id", u.user.id).maybeSingle();
    if (!link) return json({ error: "Instagram aún no está conectado.", code: "not_connected" }, 404);
    let token = link.token as string;
    if (Date.now() - new Date(link.refreshed_at as string).getTime() > 50 * 86400e3) {
      try { token = await refresh(token); await admin.from("ig_links").update({ token, refreshed_at: new Date().toISOString() }).eq("user_id", u.user.id); } catch { /* se intenta con el actual */ }
    }
    const info = await me(token);
    return json({ ok: true, username: info.username, followers: info.followers_count ?? null, media: info.media_count ?? null });
  } catch (e) {
    return json({ error: "Instagram: " + ((e as Error).message || "error") }, 502);
  }
});
