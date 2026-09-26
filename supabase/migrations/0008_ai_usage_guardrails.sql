create table public.ai_request_log (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  feature text not null check (feature in ('extract', 'suggest')),
  created_at timestamptz not null default now()
);

create index ai_request_log_user_day_idx
on public.ai_request_log(user_id, created_at desc);

alter table public.ai_request_log enable row level security;

create policy "users read own ai usage"
on public.ai_request_log for select
to authenticated
using (
  user_id = auth.uid()
  and public.is_household_member(household_id)
);

create policy "users create own ai usage"
on public.ai_request_log for insert
to authenticated
with check (
  user_id = auth.uid()
  and public.is_household_member(household_id)
);

grant select, insert on public.ai_request_log to authenticated;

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
  if auth.uid() is null or not public.is_household_member(target_household) then
    return false;
  end if;

  if feature_name not in ('extract', 'suggest') then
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

  insert into public.ai_request_log(household_id, user_id, feature)
  values (target_household, auth.uid(), feature_name);

  return true;
end;
$$;

revoke all on function public.consume_ai_request(uuid, text, integer) from public, anon;
grant execute on function public.consume_ai_request(uuid, text, integer) to authenticated;
