-- ============================================================
--  The Eagle Life · paso 18: tipos de recurso en la Biblioteca y observaciones de la app
--  Córrelo en Supabase → SQL Editor → + New → pegar → Run. Se puede correr más de una vez.
-- ============================================================

-- 1) Biblioteca: libro, workbook, historieta (cómic) o workbook de película, con enlaces para ver la película
alter table public.store_books add column if not exists kind text not null default 'libro';
alter table public.store_books drop constraint if exists store_books_kind_check;
alter table public.store_books add constraint store_books_kind_check check (kind in ('libro','workbook','comic','pelicula'));
alter table public.store_books add column if not exists watch_links jsonb not null default '[]'::jsonb;

-- 2) Observaciones sobre la app (las escribes en Cuaderno → Observaciones y llegan al Backoffice)
create table if not exists public.app_feedback (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete set null,
  body text not null check (char_length(body) between 2 and 8000),
  screen text,
  status text not null default 'nueva' check (status in ('nueva','en curso','resuelta','descartada')),
  created_at timestamptz not null default now()
);
alter table public.app_feedback enable row level security;
drop policy if exists "observaciones: enviar" on public.app_feedback;
create policy "observaciones: enviar" on public.app_feedback for insert to authenticated with check (user_id = auth.uid());
drop policy if exists "observaciones: ver" on public.app_feedback;
create policy "observaciones: ver" on public.app_feedback for select to authenticated using (user_id = auth.uid() or public.is_admin());
drop policy if exists "observaciones: admin" on public.app_feedback;
create policy "observaciones: admin" on public.app_feedback for update to authenticated using (public.is_admin()) with check (public.is_admin());

notify pgrst, 'reload schema';
