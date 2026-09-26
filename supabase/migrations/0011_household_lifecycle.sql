create or replace function public.leave_household()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  target_household uuid;
  remaining_members integer;
begin
  if auth.uid() is null then
    raise exception 'authentication required';
  end if;

  select household_id into target_household
  from public.household_members
  where user_id = auth.uid()
  limit 1;

  if target_household is null then
    return;
  end if;

  insert into public.audit_events(
    household_id, actor_user_id, event_type
  ) values (
    target_household, auth.uid(), 'member_left'
  );

  delete from public.household_members
  where household_id = target_household
    and user_id = auth.uid();

  select count(*)
  into remaining_members
  from public.household_members
  where household_id = target_household;

  if remaining_members = 0 then
    delete from public.households
    where id = target_household;
  end if;
end;
$$;

revoke all on function public.leave_household() from public, anon;
grant execute on function public.leave_household() to authenticated;
