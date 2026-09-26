-- Fix pgcrypto lookup inside SECURITY DEFINER invite functions.
-- pgcrypto is installed in the extensions schema, so qualify gen_random_bytes.

create or replace function public.create_household_with_invite(
  display_name text
)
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
  new_household uuid;
  new_code text;
  new_expiry timestamptz := now() + interval '24 hours';
begin
  if auth.uid() is null then
    raise exception 'authentication required';
  end if;

  if exists (
    select 1
    from public.household_members
    where user_id = auth.uid()
  ) then
    raise exception 'user already belongs to a household';
  end if;

  new_code := upper(
    substr(
      encode(extensions.gen_random_bytes(6), 'hex'),
      1,
      8
    )
  );

  insert into public.households(name)
  values ('Our luvu')
  returning id into new_household;

  insert into public.household_members(
    household_id,
    user_id,
    display_name
  )
  values (
    new_household,
    auth.uid(),
    coalesce(nullif(trim(display_name), ''), 'Me')
  );

  insert into public.household_invites(
    household_id,
    code,
    created_by,
    expires_at
  )
  values (
    new_household,
    new_code,
    auth.uid(),
    new_expiry
  );

  return query
  select new_household, new_code, new_expiry;
end;
$$;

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
    select
      active_invite.household_id,
      active_invite.code,
      active_invite.expires_at;
    return;
  end if;

  new_code := upper(
    substr(
      encode(extensions.gen_random_bytes(6), 'hex'),
      1,
      8
    )
  );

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

  return query
  select current_household, new_code, new_expiry;
end;
$$;

revoke all on function public.create_household_with_invite(text) from public, anon;
revoke all on function public.get_or_create_household_invite() from public, anon;
grant execute on function public.create_household_with_invite(text) to authenticated;
grant execute on function public.get_or_create_household_invite() to authenticated;
