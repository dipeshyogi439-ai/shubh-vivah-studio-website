-- Applied to the live Shubh Vivah Studio Supabase project.
-- Keeps the exact-ID guest RPC policy and removes broad public table reads.
begin;
drop policy if exists "Public read invitations" on public.invitations;
commit;
