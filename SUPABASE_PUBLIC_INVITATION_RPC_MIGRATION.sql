-- Shubh Vivah Studio: guest invitation lookup.
-- SECURITY INVOKER keeps RLS active. The RPC sets a transaction-local ID,
-- and the anon policy permits only that exact invitation row.
-- Keep the old "Public read invitations" policy until all live guest pages
-- have been deployed to use this RPC and verified.

create or replace function public.get_public_invitation(p_id text)
returns jsonb
language plpgsql
volatile
security invoker
set search_path = ''
as $function$
declare
  invitation_data jsonb;
begin
  if p_id is null or length(p_id) > 200 then
    return null;
  end if;

  perform pg_catalog.set_config('svs.public_invitation_id', p_id, true);

  select i.data
    into invitation_data
  from public.invitations as i
  where i.id = p_id
  limit 1;

  return invitation_data;
end;
$function$;

revoke all on function public.get_public_invitation(text) from public, authenticated;
grant execute on function public.get_public_invitation(text) to anon;

drop policy if exists "Public guest invitation by exact id" on public.invitations;
create policy "Public guest invitation by exact id"
on public.invitations
for select
to anon
using (id = (select current_setting('svs.public_invitation_id', true)));
