create table public.routine_observations (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  source_type text not null check (source_type in ('shared_item','plan','ask','moment')),
  source_id uuid not null,
  signature text not null,
  label text not null,
  observed_at timestamptz not null default now(),
  scheduled_at timestamptz,
  local_weekday smallint not null check (local_weekday between 0 and 6),
  local_minute smallint check (local_minute between 0 and 1439),
  completion_offset_minutes integer,
  preparation_minutes integer check (preparation_minutes is null or preparation_minutes >= 0),
  travel_minutes integer check (travel_minutes is null or travel_minutes >= 0),
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  unique(household_id, source_type, source_id, signature)
);

create table public.routine_profiles (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  signature text not null,
  label text not null,
  local_weekday smallint check (local_weekday between 0 and 6),
  typical_local_minute smallint check (typical_local_minute between 0 and 1439),
  occurrence_count integer not null default 0 check (occurrence_count >= 0),
  average_completion_offset_minutes double precision,
  average_preparation_minutes double precision,
  average_travel_minutes double precision,
  confidence double precision not null default 0 check (confidence between 0 and 1),
  status text not null default 'observing' check (status in ('observing','candidate','approved','stale')),
  last_observed_at timestamptz,
  candidate_memory_id uuid references public.shared_memories(id) on delete set null,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(household_id, signature, local_weekday)
);

create index routine_observations_household_signature_idx
  on public.routine_observations(household_id, signature, local_weekday, observed_at desc);

create index routine_profiles_household_status_idx
  on public.routine_profiles(household_id, status, confidence desc);

alter table public.routine_observations enable row level security;
alter table public.routine_profiles enable row level security;

create policy "members read routine observations"
on public.routine_observations for select
to authenticated
using (public.is_household_member(household_id));

create policy "members create own routine observations"
on public.routine_observations for insert
to authenticated
with check (
  user_id = (select auth.uid())
  and public.is_household_member(household_id)
);

create policy "members read routine profiles"
on public.routine_profiles for select
to authenticated
using (public.is_household_member(household_id));

grant select, insert on public.routine_observations to authenticated;
grant select on public.routine_profiles to authenticated;

create or replace function public.refresh_routine_profile(
  target_household uuid,
  target_signature text,
  target_weekday smallint
)
returns public.routine_profiles
language plpgsql
security invoker
set search_path = public
as $$
declare
  profile public.routine_profiles;
  sample_count integer;
  newest timestamptz;
  typical_minute integer;
  avg_offset double precision;
  avg_prep double precision;
  avg_travel double precision;
  profile_confidence double precision;
  profile_status text;
  profile_label text;
begin
  if auth.uid() is null
     or not public.is_household_member(target_household) then
    raise exception 'forbidden';
  end if;

  select
    count(*),
    max(observed_at),
    round(avg(local_minute))::integer,
    avg(completion_offset_minutes),
    avg(preparation_minutes),
    avg(travel_minutes),
    max(label)
  into
    sample_count,
    newest,
    typical_minute,
    avg_offset,
    avg_prep,
    avg_travel,
    profile_label
  from public.routine_observations
  where household_id = target_household
    and signature = target_signature
    and local_weekday = target_weekday
    and observed_at >= now() - interval '120 days';

  profile_confidence := least(
    0.95,
    greatest(0, (sample_count - 1) * 0.18)
  );

  profile_status := case
    when sample_count >= 5 and profile_confidence >= 0.70 then 'candidate'
    when sample_count >= 2 then 'observing'
    else 'observing'
  end;

  insert into public.routine_profiles(
    household_id,
    signature,
    label,
    local_weekday,
    typical_local_minute,
    occurrence_count,
    average_completion_offset_minutes,
    average_preparation_minutes,
    average_travel_minutes,
    confidence,
    status,
    last_observed_at,
    updated_at
  )
  values (
    target_household,
    target_signature,
    coalesce(profile_label, target_signature),
    target_weekday,
    typical_minute,
    sample_count,
    avg_offset,
    avg_prep,
    avg_travel,
    profile_confidence,
    profile_status,
    newest,
    now()
  )
  on conflict (household_id, signature, local_weekday)
  do update set
    label = excluded.label,
    typical_local_minute = excluded.typical_local_minute,
    occurrence_count = excluded.occurrence_count,
    average_completion_offset_minutes = excluded.average_completion_offset_minutes,
    average_preparation_minutes = excluded.average_preparation_minutes,
    average_travel_minutes = excluded.average_travel_minutes,
    confidence = excluded.confidence,
    status = case
      when public.routine_profiles.status = 'approved' then 'approved'
      else excluded.status
    end,
    last_observed_at = excluded.last_observed_at,
    updated_at = now()
  returning * into profile;

  return profile;
end;
$$;

revoke all on function public.refresh_routine_profile(uuid, text, smallint) from public, anon;
grant execute on function public.refresh_routine_profile(uuid, text, smallint) to authenticated;
