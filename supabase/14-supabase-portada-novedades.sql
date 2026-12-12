-- ============================================================
--  The Eagle Life · paso 14: portada del sitio y novedad (video emergente) desde el Backoffice
--  Necesita el paso 9 (bucket «medios»). Córrelo en Supabase → SQL Editor → + New → pegar → Run
-- ============================================================
insert into public.app_settings (key, value) values ('site', '{}'::jsonb)
on conflict (key) do nothing;

-- Todos (incluso sin cuenta) pueden LEER la portada y la novedad; editarlas sigue siendo solo para administradores.
create or replace function public.site_settings()
returns jsonb language sql security definer set search_path = public stable as $$
  select coalesce((select value from public.app_settings where key = 'site'), '{}'::jsonb);
$$;
grant execute on function public.site_settings() to anon, authenticated;
