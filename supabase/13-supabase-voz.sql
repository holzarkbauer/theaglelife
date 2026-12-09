-- ============================================================
--  The Eagle Life · paso 13: bucket privado para guardar los audios de tu voz (ElevenLabs)
--  Córrelo en Supabase → SQL Editor → + New → pegar → Run
-- ============================================================
insert into storage.buckets (id, name, public) values ('voz', 'voz', false)
on conflict (id) do nothing;
-- Solo la función «voz» (con su llave de servicio) escribe y firma enlaces; nadie más puede listar ni subir.
