-- ============================================================
--  The Eagle Life · paso 15: refuerzos de seguridad (revisión ECC)
--  Córrelo en Supabase → SQL Editor → + New → pegar → Run. Se puede correr más de una vez.
-- ============================================================

-- 1) IA: reserva atómica de tokens (la función «coach» descuenta ANTES de llamar a Claude y ajusta después)
create or replace function public.adjust_ai_usage(uid uuid, d_haiku bigint, d_opus bigint)
returns json language sql security definer set search_path = public as $$
  insert into public.ai_tokens as t (user_id, month, tokens, opus)
  values (uid, date_trunc('month', now())::date, greatest(d_haiku, 0), greatest(d_opus, 0))
  on conflict (user_id, month) do update
    set tokens = greatest(t.tokens + d_haiku, 0), opus = greatest(t.opus + d_opus, 0)
  returning json_build_object('haiku', t.tokens, 'opus', t.opus);
$$;
revoke all on function public.adjust_ai_usage(uuid, bigint, bigint) from public, anon, authenticated;
grant execute on function public.adjust_ai_usage(uuid, bigint, bigint) to service_role;

-- 2) Voz clonada: contador diario en la base de datos (compartido entre servidores)
create table if not exists public.voice_usage (user_id uuid not null, day date not null, n int not null default 0, primary key (user_id, day));
alter table public.voice_usage enable row level security;
create or replace function public.bump_voice_usage(uid uuid)
returns int language sql security definer set search_path = public as $$
  insert into public.voice_usage (user_id, day, n) values (uid, current_date, 1)
  on conflict (user_id, day) do update set n = public.voice_usage.n + 1
  returning n;
$$;
revoke all on function public.bump_voice_usage(uuid) from public, anon, authenticated;
grant execute on function public.bump_voice_usage(uuid) to service_role;

-- 3) Libros privados: el invitado debe tener el correo CONFIRMADO (evita que alguien se registre con el correo de otro)
create or replace function public.can_view_book(bid uuid)
returns boolean language sql security definer set search_path = public stable as $$
  select public.is_admin()
    or exists (select 1 from public.store_viewers v join auth.users u on lower(u.email) = lower(v.email)
               where v.book_id = bid and u.id = auth.uid() and u.email_confirmed_at is not null)
    or (auth.uid() is not null and public.user_tier() >= 1 and exists (
          select 1 from public.store_books b where b.id = bid and b.included and b.active and b.visibility = 'public'));
$$;
grant execute on function public.can_view_book(uuid) to anon, authenticated;

-- 4) Solicitudes de autor: nadie puede crear una a nombre de otra cuenta
drop policy if exists "autores: enviar" on public.author_applications;
create policy "autores: enviar" on public.author_applications for insert to anon, authenticated
  with check (status = 'pending' and (user_id is null or user_id = auth.uid()));

-- 5) Límites de tamaño y tipo en los espacios de archivos
update storage.buckets set file_size_limit = 10485760,  allowed_mime_types = array['image/jpeg','image/png','image/webp','image/gif'] where id = 'vision';
update storage.buckets set file_size_limit = 104857600 where id = 'libros';
update storage.buckets set file_size_limit = 52428800 where id = 'medios';

notify pgrst, 'reload schema';
