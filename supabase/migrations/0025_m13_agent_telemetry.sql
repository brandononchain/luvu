create table public.ai_agent_runs (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  thread_id uuid references public.agent_threads(id) on delete set null,
  model text not null,
  feature text not null default 'agent',
  memory_count integer not null default 0 check (memory_count >= 0),
  routine_count integer not null default 0 check (routine_count >= 0),
  proposed_action_count integer not null default 0 check (proposed_action_count >= 0),
  input_tokens integer,
  output_tokens integer,
  total_tokens integer,
  latency_ms integer not null check (latency_ms >= 0),
  status text not null check (status in ('ok','provider_error','empty_response','internal_error')),
  created_at timestamptz not null default now()
);

create index ai_agent_runs_household_created_idx
  on public.ai_agent_runs(household_id, created_at desc);

create index ai_agent_runs_user_created_idx
  on public.ai_agent_runs(user_id, created_at desc);

alter table public.ai_agent_runs enable row level security;

create policy "users create own agent telemetry"
on public.ai_agent_runs for insert
to authenticated
with check (
  user_id = (select auth.uid())
  and public.is_household_member(household_id)
);

create policy "users read own agent telemetry"
on public.ai_agent_runs for select
to authenticated
using (
  user_id = (select auth.uid())
  and public.is_household_member(household_id)
);

grant select, insert on public.ai_agent_runs to authenticated;
