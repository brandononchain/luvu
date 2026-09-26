alter table public.ai_request_log
  drop constraint if exists ai_request_log_feature_check;

alter table public.ai_request_log
  add constraint ai_request_log_feature_check
  check (
    feature in (
      'extract',
      'suggest',
      'agent',
      'memory',
      'embedding'
    )
  );

create or replace function public.consume_ai_request(
  target_household uuid,
  feature_name text,
  daily_limit integer default 200
)
returns boolean
language plpgsql
security invoker
set search_path = public
as $$
declare
  used integer;
begin
  if auth.uid() is null
     or not public.is_household_member(target_household) then
    return false;
  end if;

  if feature_name not in (
    'extract',
    'suggest',
    'agent',
    'memory',
    'embedding'
  ) then
    return false;
  end if;

  select count(*)
  into used
  from public.ai_request_log
  where user_id = auth.uid()
    and feature = feature_name
    and created_at >= date_trunc('day', now());

  if used >= daily_limit then
    return false;
  end if;

  insert into public.ai_request_log(
    household_id,
    user_id,
    feature
  )
  values (
    target_household,
    auth.uid(),
    feature_name
  );

  return true;
end;
$$;

revoke all on function public.consume_ai_request(
  uuid, text, integer
) from public, anon;

grant execute on function public.consume_ai_request(
  uuid, text, integer
) to authenticated;
