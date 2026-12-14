-- ============================================================
--  The Eagle Life · paso 16: Podcast (mensajes públicos, sin registro)
--  Córrelo en Supabase → SQL Editor → + New → pegar → Run
-- ============================================================
create table if not exists public.podcast_episodes (
  id uuid primary key default gen_random_uuid(),
  num int not null,
  title text not null,
  topic text,
  description text,
  published_on date not null default current_date,
  audio_url text not null,
  video_url text,
  duration int,
  is_published boolean not null default true,
  created_at timestamptz not null default now()
);
create unique index if not exists podcast_num_idx on public.podcast_episodes (num);
alter table public.podcast_episodes enable row level security;

drop policy if exists "podcast: leer" on public.podcast_episodes;
create policy "podcast: leer" on public.podcast_episodes for select to anon, authenticated
  using (is_published or public.is_admin());
drop policy if exists "podcast: admin" on public.podcast_episodes;
create policy "podcast: admin" on public.podcast_episodes for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- Mensaje #1 (el audio ya viene dentro del sitio)
insert into public.podcast_episodes (num, title, topic, published_on, audio_url, video_url, duration)
values (1, 'Hacer las mismas cosas', 'Hábitos', '2026-12-13', '/podcast/audio/001-hacer-las-mismas-cosas.mp3', '/app/fondos/c05.mp4', 508)
on conflict (num) do nothing;

notify pgrst, 'reload schema';
