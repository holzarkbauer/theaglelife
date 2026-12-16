-- ============================================================
--  The Eagle Life · paso 19: conexión con Instagram (seguidores reales en el tablero)
--  Córrelo en Supabase → SQL Editor → + New → pegar → Run
-- ============================================================
create table if not exists public.ig_links (
  user_id uuid primary key references auth.users(id) on delete cascade,
  token text not null,
  username text,
  refreshed_at timestamptz not null default now()
);
alter table public.ig_links enable row level security;
-- sin políticas: el token solo lo lee el servidor (función «instagram»), nunca el navegador
create or replace function public.ig_status()
returns json language sql security definer set search_path = public stable as $$
  select json_build_object('connected', count(*) > 0, 'username', max(username)) from public.ig_links where user_id = auth.uid();
$$;
grant execute on function public.ig_status() to authenticated;
notify pgrst, 'reload schema';
