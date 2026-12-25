
-- Shubh Vivah Studio: current safe invitation/order/profile policies.
-- Apply after the private admin helper exists. No rows or tables are deleted.
begin;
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

drop policy if exists "Public insert invitations" on public.invitations;
drop policy if exists "Public update invitations" on public.invitations;
drop policy if exists "customers create own invitations" on public.invitations;
drop policy if exists "customers update own invitations" on public.invitations;
drop policy if exists "SVS customer insert own invitations" on public.invitations;
drop policy if exists "SVS customer update own invitations" on public.invitations;
drop policy if exists "SVS customer read own invitations" on public.invitations;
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

drop policy if exists "profile_insert_own" on public.profiles;
drop policy if exists "profile_update_own" on public.profiles;
drop policy if exists "SVS profile insert customer only" on public.profiles;
create policy "SVS profile insert customer only" on public.profiles
for insert to authenticated with check (id = (select auth.uid()) and role = 'customer');
revoke all on function public.is_admin() from public, anon, authenticated;
commit;
