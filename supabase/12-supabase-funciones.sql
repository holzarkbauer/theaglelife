-- ============================================================
--  The Eagle Life · paso 12: funciones de la app configurables desde el backoffice
--  (menú en rueda, selección, diccionario, traductor, glosario, narrador, reloj…)
--  Córrelo en Supabase → SQL Editor → + New → pegar → Run
-- ============================================================
insert into public.app_settings (key, value) values
  ('features', '{"wheel":true,"floatNav":true,"select":true,"dict":true,"translate":true,"gloss":true,"narrator":true,"share":true,"clock":true,"clockMin":5,"clock24":false,"launcher":true,"wheelTracker":true}')
on conflict (key) do nothing;

-- Todos (incluso sin cuenta) pueden LEER solo las funciones activas; editarlas sigue siendo solo para administradores.
create or replace function public.app_features()
returns jsonb language sql security definer set search_path = public stable as $$
  select coalesce((select value from public.app_settings where key = 'features'), '{}'::jsonb);
$$;
grant execute on function public.app_features() to anon, authenticated;
