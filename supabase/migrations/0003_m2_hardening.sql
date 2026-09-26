grant usage on schema public to authenticated;
grant select on public.households to authenticated;
grant select on public.household_members to authenticated;
grant select, insert, update on public.shared_items to authenticated;
grant select, insert, update on public.ai_extractions to authenticated;
grant select on public.household_invites to authenticated;

grant execute on function public.is_household_member(uuid) to authenticated;
grant execute on function public.create_household_with_invite(text) to authenticated;
grant execute on function public.accept_household_invite(text, text) to authenticated;
grant execute on function public.current_household_id() to authenticated;

create or replace function public.get_or_create_household_invite()
returns table (
  household_id uuid,
  invite_code text,
  expires_at timestamptz
)
language plpgsql
security definer
set search_path = public
as $$
declare
  current_household uuid;
  active_invite public.household_invites%rowtype;
  member_count integer;
  new_code text;
  new_expiry timestamptz := now() + interval '24 hours';
begin
  if auth.uid() is null then
    raise exception 'authentication required';
  end if;

  select hm.household_id
  into current_household
  from public.household_members hm
  where hm.user_id = auth.uid()
  limit 1;

  if current_household is null then
    return;
  end if;

  select count(*)
  into member_count
  from public.household_members
  where household_members.household_id = current_household;

  if member_count >= 2 then
    return;
  end if;

  select *
  into active_invite
  from public.household_invites hi
  where hi.household_id = current_household
    and hi.accepted_at is null
    and hi.expires_at > now()
  order by hi.created_at desc
  limit 1;

  if active_invite.id is not null then
    return query
    select active_invite.household_id, active_invite.code, active_invite.expires_at;
    return;
  end if;

  new_code := upper(substr(encode(gen_random_bytes(6), 'hex'), 1, 8));

  insert into public.household_invites(
    household_id,
    code,
    created_by,
    expires_at
  )
  values (
    current_household,
    new_code,
    auth.uid(),
    new_expiry
  );

  return query select current_household, new_code, new_expiry;
end;
$$;

grant execute on function public.get_or_create_household_invite() to authenticated;

alter table public.shared_items replica identity full;
