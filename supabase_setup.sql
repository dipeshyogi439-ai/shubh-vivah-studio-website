
-- Shubh Vivah Studio — safe baseline setup.
-- Additive and non-destructive: does not delete rows or drop tables.
-- For the already configured production project, the current live status is documented
-- in WORK_COMPLETED_25_DEC_2026.txt. Keep the two security migrations alongside this file.

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  role text not null default 'customer' check (role in ('customer','admin')),
  created_at timestamptz not null default now()
);

create table if not exists public.invitations (
  id text primary key,
  user_id uuid references auth.users(id) on delete set null,
  template text,
  data jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
alter table public.invitations add column if not exists user_id uuid references auth.users(id) on delete set null;
alter table public.invitations add column if not exists template text;
alter table public.invitations add column if not exists data jsonb not null default '{}'::jsonb;
alter table public.invitations add column if not exists created_at timestamptz not null default now();

create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid references auth.users(id) on delete cascade,
  user_id uuid references auth.users(id) on delete cascade,
  customer_name text,
  mobile text,
  package_name text,
  design_name text,
  requirements text,
  amount_paise integer not null default 0 check (amount_paise >= 0),
  currency text not null default 'INR',
  status text not null default 'pending',
  order_status text not null default 'pending',
  payment_status text not null default 'unpaid',
  razorpay_order_id text,
  razorpay_payment_id text,
  customer_note text,
  created_at timestamptz not null default now()
);
alter table public.orders add column if not exists customer_id uuid references auth.users(id) on delete cascade;
alter table public.orders add column if not exists user_id uuid references auth.users(id) on delete cascade;
alter table public.orders add column if not exists package_name text;
alter table public.orders add column if not exists design_name text;
alter table public.orders add column if not exists amount_paise integer not null default 0;
alter table public.orders add column if not exists currency text not null default 'INR';
alter table public.orders add column if not exists status text not null default 'pending';
alter table public.orders add column if not exists order_status text not null default 'pending';
alter table public.orders add column if not exists payment_status text not null default 'unpaid';
alter table public.orders add column if not exists razorpay_order_id text;
alter table public.orders add column if not exists razorpay_payment_id text;
alter table public.orders add column if not exists created_at timestamptz not null default now();

create index if not exists invitations_user_id_idx on public.invitations(user_id);
create index if not exists orders_customer_created_idx on public.orders(customer_id, created_at desc);
create index if not exists orders_user_created_idx on public.orders(user_id, created_at desc);

alter table public.profiles enable row level security;
alter table public.invitations enable row level security;
alter table public.orders enable row level security;

create schema if not exists private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;

create or replace function private.is_admin()
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.profiles
    where id = (select auth.uid()) and role = 'admin'
  );
$$;
revoke all on function private.is_admin() from public, anon;
grant execute on function private.is_admin() to authenticated;

drop policy if exists "profile_insert_own" on public.profiles;
drop policy if exists "profile_update_own" on public.profiles;
drop policy if exists "profile_select_own" on public.profiles;
drop policy if exists "SVS profile insert customer only" on public.profiles;
create policy "SVS profile insert customer only" on public.profiles
for insert to authenticated with check (id = (select auth.uid()) and role = 'customer');
drop policy if exists "Read own profile" on public.profiles;
create policy "Read own profile" on public.profiles
for select to authenticated using (id = (select auth.uid()) or private.is_admin());
drop policy if exists "Update own profile" on public.profiles;
create policy "Update own profile" on public.profiles
for update to authenticated
using (id = (select auth.uid()) or private.is_admin())
with check (private.is_admin() or (id = (select auth.uid()) and role = 'customer'));

drop policy if exists "Public insert invitations" on public.invitations;
drop policy if exists "Public update invitations" on public.invitations;
drop policy if exists "customers create own invitations" on public.invitations;
drop policy if exists "customers update own invitations" on public.invitations;
drop policy if exists "SVS customer insert own invitations" on public.invitations;
drop policy if exists "SVS customer update own invitations" on public.invitations;
drop policy if exists "SVS customer read own invitations" on public.invitations;
drop policy if exists "Public read invitations" on public.invitations;
create policy "Public read invitations" on public.invitations
for select to anon, authenticated using (true);
create policy "SVS customer insert own invitations" on public.invitations
for insert to authenticated with check (user_id = (select auth.uid()) or private.is_admin());
create policy "SVS customer read own invitations" on public.invitations
for select to authenticated using (user_id = (select auth.uid()) or private.is_admin());
create policy "SVS customer update own invitations" on public.invitations
for update to authenticated
using (user_id = (select auth.uid()) or private.is_admin())
with check (user_id = (select auth.uid()) or private.is_admin());

drop policy if exists "Create own orders" on public.orders;
drop policy if exists "orders_insert_own" on public.orders;
drop policy if exists "customers create own orders" on public.orders;
drop policy if exists "Read own orders" on public.orders;
create policy "Read own orders" on public.orders
for select to authenticated
using (customer_id = (select auth.uid()) or user_id = (select auth.uid()) or private.is_admin());

create or replace function private.handle_new_user()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.profiles(id, full_name, role)
  values (new.id, coalesce(new.raw_user_meta_data->>'full_name',''), 'customer')
  on conflict (id) do nothing;
  return new;
end;
$$;
revoke all on function private.handle_new_user() from public, anon, authenticated;
drop trigger if exists svs_on_auth_user_created on auth.users;
create trigger svs_on_auth_user_created after insert on auth.users
for each row execute function private.handle_new_user();

-- Never create browser policies for orders INSERT or payment-status UPDATE.
