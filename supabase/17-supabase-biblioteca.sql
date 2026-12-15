-- ============================================================
--  The Eagle Life · paso 17: Biblioteca digital (préstamo tipo biblioteca pública, permisos y donaciones)
--  Córrelo en Supabase → SQL Editor → + New → pegar → Run. Se puede correr más de una vez.
--  Necesita los pasos 4, 6, 11 y 15.
-- ============================================================

-- 1) Datos de cada recurso: modo de acceso, ejemplares, permiso del titular y donación
alter table public.store_books add column if not exists access_mode   text not null default 'loan';
alter table public.store_books add column if not exists copies        int  not null default 10;
alter table public.store_books add column if not exists loan_days     int  not null default 14;
alter table public.store_books add column if not exists rights_status text not null default 'pending';
alter table public.store_books add column if not exists rights_holder text;
alter table public.store_books add column if not exists rights_contact text;
alter table public.store_books add column if not exists rights_note   text;
alter table public.store_books add column if not exists donate_on     boolean not null default true;
alter table public.store_books add column if not exists donate_amounts int[] not null default '{10,20,50}';
alter table public.store_books add column if not exists donate_currency text not null default 'PEN';
alter table public.store_books add column if not exists donate_link   text;
alter table public.store_books add column if not exists donate_note   text;

alter table public.store_books drop constraint if exists store_books_access_mode_check;
alter table public.store_books add constraint store_books_access_mode_check check (access_mode in ('loan','sale','free'));
alter table public.store_books drop constraint if exists store_books_rights_status_check;
alter table public.store_books add constraint store_books_rights_status_check check (rights_status in ('pending','authorized','denied'));
alter table public.store_books drop constraint if exists store_books_copies_check;
alter table public.store_books add constraint store_books_copies_check check (copies between 1 and 100);
alter table public.store_books drop constraint if exists store_books_loan_days_check;
alter table public.store_books add constraint store_books_loan_days_check check (loan_days between 1 and 60);
-- el precio puede ser 0 en préstamo o libre
alter table public.store_books drop constraint if exists store_books_price_cents_check;
alter table public.store_books add constraint store_books_price_cents_check check (price_cents >= 0);

-- 2) Préstamos (como una biblioteca pública: N ejemplares, cada uno lo usa una persona a la vez)
create table if not exists public.book_loans (
  id uuid primary key default gen_random_uuid(),
  book_id uuid not null references public.store_books(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  started_at timestamptz not null default now(),
  due_at timestamptz not null,
  returned_at timestamptz
);
create unique index if not exists book_loans_one_active on public.book_loans (book_id, user_id) where returned_at is null;
alter table public.book_loans enable row level security;
drop policy if exists "prestamos: ver los míos" on public.book_loans;
create policy "prestamos: ver los míos" on public.book_loans for select to authenticated using (user_id = auth.uid() or public.is_admin());

create table if not exists public.book_waitlist (
  book_id uuid not null references public.store_books(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (book_id, user_id)
);
alter table public.book_waitlist enable row level security;
drop policy if exists "espera: ver la mía" on public.book_waitlist;
create policy "espera: ver la mía" on public.book_waitlist for select to authenticated using (user_id = auth.uid() or public.is_admin());

-- ¿puede esta persona pedir prestado este libro? (permiso del titular o invitación del administrador)
create or replace function public.can_borrow(bid uuid)
returns boolean language sql security definer set search_path = public stable as $$
  select exists (select 1 from public.store_books b where b.id = bid and b.active and b.access_mode = 'loan'
    and (b.rights_status = 'authorized'
         or exists (select 1 from public.store_viewers v join auth.users u on lower(u.email) = lower(v.email)
                    where v.book_id = bid and u.id = auth.uid() and u.email_confirmed_at is not null)));
$$;

-- estado del préstamo para la app
create or replace function public.loan_status(bid uuid)
returns json language plpgsql security definer set search_path = public stable as $$
declare b public.store_books; act int; mine public.book_loans; pos int;
begin
  select * into b from public.store_books where id = bid;
  if not found then return null; end if;
  select count(*) into act from public.book_loans where book_id = bid and returned_at is null and due_at > now();
  select * into mine from public.book_loans where book_id = bid and user_id = auth.uid() and returned_at is null and due_at > now() limit 1;
  select count(*) + 1 into pos from public.book_waitlist w where w.book_id = bid
    and w.created_at < coalesce((select created_at from public.book_waitlist where book_id = bid and user_id = auth.uid()), now() + interval '100 years');
  return json_build_object('copies', b.copies, 'on_loan', act, 'available', greatest(b.copies - act, 0),
    'mine_due', mine.due_at, 'can_borrow', public.can_borrow(bid),
    'waiting', exists (select 1 from public.book_waitlist where book_id = bid and user_id = auth.uid()),
    'wait_pos', pos);
end; $$;
grant execute on function public.loan_status(uuid) to authenticated;

create or replace function public.borrow_book(bid uuid)
returns json language plpgsql security definer set search_path = public as $$
declare b public.store_books; act int; first_wait uuid; d timestamptz;
begin
  if auth.uid() is null then return json_build_object('ok', false, 'why', 'login'); end if;
  if not public.can_borrow(bid) then return json_build_object('ok', false, 'why', 'not_allowed'); end if;
  select * into b from public.store_books where id = bid for update;     -- bloquea: evita prestar dos veces el mismo ejemplar
  update public.book_loans set returned_at = due_at where book_id = bid and returned_at is null and due_at <= now();
  select due_at into d from public.book_loans where book_id = bid and user_id = auth.uid() and returned_at is null;
  if d is not null then return json_build_object('ok', true, 'due', d); end if;
  select count(*) into act from public.book_loans where book_id = bid and returned_at is null;
  select user_id into first_wait from public.book_waitlist where book_id = bid order by created_at limit 1;
  if act >= b.copies or (first_wait is not null and first_wait <> auth.uid() and act >= b.copies - 1) then
    insert into public.book_waitlist (book_id, user_id) values (bid, auth.uid()) on conflict do nothing;
    return json_build_object('ok', false, 'why', 'full');
  end if;
  insert into public.book_loans (book_id, user_id, due_at) values (bid, auth.uid(), now() + make_interval(days => b.loan_days)) returning due_at into d;
  delete from public.book_waitlist where book_id = bid and user_id = auth.uid();
  return json_build_object('ok', true, 'due', d);
end; $$;
grant execute on function public.borrow_book(uuid) to authenticated;

create or replace function public.return_book(bid uuid)
returns void language sql security definer set search_path = public as $$
  update public.book_loans set returned_at = now() where book_id = bid and user_id = auth.uid() and returned_at is null;
  delete from public.book_waitlist where book_id = bid and user_id = auth.uid();
$$;
grant execute on function public.return_book(uuid) to authenticated;

-- 3) Quién puede leer el libro completo
create or replace function public.can_view_book(bid uuid)
returns boolean language sql security definer set search_path = public stable as $$
  select public.is_admin()
    -- invitados por el administrador (correo confirmado) mientras se tramita el permiso
    or exists (select 1 from public.store_viewers v join auth.users u on lower(u.email) = lower(v.email)
               where v.book_id = bid and u.id = auth.uid() and u.email_confirmed_at is not null)
    -- préstamo vigente
    or exists (select 1 from public.book_loans l where l.book_id = bid and l.user_id = auth.uid() and l.returned_at is null and l.due_at > now())
    -- con permiso del titular: libre para todos con cuenta, o incluido en el plan (venta)
    or (auth.uid() is not null and exists (select 1 from public.store_books b where b.id = bid and b.active and b.rights_status = 'authorized'
          and (b.access_mode = 'free' or (b.access_mode = 'sale' and b.included and b.visibility = 'public' and public.user_tier() >= 1))));
$$;
grant execute on function public.can_view_book(uuid) to anon, authenticated;

-- 4) Donaciones (compromisos registrados; el pago se hace por el enlace o los datos que configures)
create table if not exists public.book_donations (
  id uuid primary key default gen_random_uuid(),
  book_id uuid references public.store_books(id) on delete set null,
  user_id uuid references auth.users(id) on delete set null,
  amount_cents int not null check (amount_cents between 100 and 10000000),
  currency text not null default 'PEN',
  status text not null default 'pledged' check (status in ('pledged','paid','delivered','refunded','cancelled')),
  note text,
  created_at timestamptz not null default now()
);
alter table public.book_donations enable row level security;
drop policy if exists "donaciones: registrar la mía" on public.book_donations;
create policy "donaciones: registrar la mía" on public.book_donations for insert to authenticated
  with check (user_id = auth.uid() and status = 'pledged');
drop policy if exists "donaciones: ver" on public.book_donations;
create policy "donaciones: ver" on public.book_donations for select to authenticated using (user_id = auth.uid() or public.is_admin());
drop policy if exists "donaciones: admin" on public.book_donations;
create policy "donaciones: admin" on public.book_donations for update to authenticated using (public.is_admin()) with check (public.is_admin());

-- 5) Libros que ya existían: los públicos se consideran con permiso (eran tuyos o ya autorizados) y siguen como venta/incluidos;
--    los privados quedan «permiso en trámite» (solo tú y tus invitados). Solo se aplica una vez.
update public.store_books set rights_status = 'authorized', access_mode = 'sale'
  where visibility = 'public' and rights_status = 'pending' and rights_note is null and created_at < now() - interval '1 minute';
update public.store_books set rights_note = coalesce(rights_note, '') where rights_note is null;
alter table public.store_books alter column rights_note set default '';

notify pgrst, 'reload schema';
