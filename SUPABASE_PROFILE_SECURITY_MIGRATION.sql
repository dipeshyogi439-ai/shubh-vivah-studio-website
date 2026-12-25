
-- Shubh Vivah Studio: prevent customers from assigning themselves admin.
-- Idempotent policy cleanup; does not delete profile or customer data.
begin;
drop policy if exists "profile_insert_own" on public.profiles;
drop policy if exists "profile_update_own" on public.profiles;
drop policy if exists "profile_select_own" on public.profiles;
drop policy if exists "SVS profile insert customer only" on public.profiles;
create policy "SVS profile insert customer only"
on public.profiles for insert to authenticated
with check (id = (select auth.uid()) and role = 'customer');
commit;
