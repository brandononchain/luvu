create table public.household_settings (
  household_id uuid primary key references public.households(id) on delete cascade,
  retain_ai_source_text boolean not null default false,
  little_moment_prompts boolean not null default true,
  weekly_preview boolean not null default true,
  updated_by uuid not null references auth.users(id),
  updated_at timestamptz not null default now()
);

create table public.device_registrations (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  platform text not null check (platform in ('ios')),
  push_token text not null,
  app_version text,
  last_seen_at timestamptz not null default now(),
  unique(user_id, push_token)
);

create table public.mutation_receipts (
  idempotency_key uuid primary key,
  household_id uuid not null references public.households(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  operation text not null,
  resource_id uuid,
  created_at timestamptz not null default now()
);

create table public.audit_events (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  actor_user_id uuid references auth.users(id) on delete set null,
  event_type text not null,
  resource_type text,
  resource_id uuid,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

alter table public.household_settings enable row level security;
alter table public.device_registrations enable row level security;
alter table public.mutation_receipts enable row level security;
alter table public.audit_events enable row level security;

create policy "members manage household settings"
on public.household_settings for all to authenticated
using (public.is_household_member(household_id))
with check (public.is_household_member(household_id) and updated_by = auth.uid());

create policy "users manage own device registrations"
on public.device_registrations for all to authenticated
using (user_id = auth.uid() and public.is_household_member(household_id))
with check (user_id = auth.uid() and public.is_household_member(household_id));

create policy "users read own mutation receipts"
on public.mutation_receipts for select to authenticated
using (user_id = auth.uid() and public.is_household_member(household_id));

create policy "users create own mutation receipts"
on public.mutation_receipts for insert to authenticated
with check (user_id = auth.uid() and public.is_household_member(household_id));

create policy "members read audit events"
on public.audit_events for select to authenticated
using (public.is_household_member(household_id));

grant select, insert, update on public.household_settings to authenticated;
grant select, insert, update, delete on public.device_registrations to authenticated;
grant select, insert on public.mutation_receipts to authenticated;
grant select on public.audit_events to authenticated;

create or replace function public.leave_household()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  target_household uuid;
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

  delete from public.household_members
  where household_id = target_household
    and user_id = auth.uid();

  insert into public.audit_events(
    household_id, actor_user_id, event_type
  ) values (
    target_household, auth.uid(), 'member_left'
  );
end;
$$;

-- SECURITY DEFINER functions are APIs; revoke implicit PUBLIC/anon execute.
revoke all on function public.is_household_member(uuid) from public, anon;
revoke all on function public.create_household_with_invite(text) from public, anon;
revoke all on function public.accept_household_invite(text, text) from public, anon;
revoke all on function public.current_household_id() from public, anon;
revoke all on function public.get_or_create_household_invite() from public, anon;
revoke all on function public.leave_household() from public, anon;

grant execute on function public.is_household_member(uuid) to authenticated;
grant execute on function public.create_household_with_invite(text) to authenticated;
grant execute on function public.accept_household_invite(text, text) to authenticated;
grant execute on function public.current_household_id() to authenticated;
grant execute on function public.get_or_create_household_invite() to authenticated;
grant execute on function public.leave_household() to authenticated;

create or replace function public.prune_unretained_ai_source_text()
returns trigger
language plpgsql
security invoker
set search_path = public
as $$
declare
  retain boolean := false;
begin
  select coalesce(hs.retain_ai_source_text, false)
  into retain
  from public.household_settings hs
  where hs.household_id = new.household_id;

  if not retain then
    new.source_text := null;
  end if;

  return new;
end;
$$;

create trigger ai_extractions_apply_retention
before insert on public.ai_extractions
for each row execute function public.prune_unretained_ai_source_text();
