create table public.agent_threads (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  created_by uuid references auth.users(id) on delete set null,
  title text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.agent_messages (
  id uuid primary key default gen_random_uuid(),
  thread_id uuid not null references public.agent_threads(id) on delete cascade,
  household_id uuid not null references public.households(id) on delete cascade,
  user_id uuid references auth.users(id) on delete set null,
  role text not null check (role in ('user','assistant')),
  content text not null,
  proposed_actions jsonb not null default '[]'::jsonb,
  memory_document_ids uuid[] not null default '{}',
  created_at timestamptz not null default now()
);

create index agent_threads_household_updated_idx
  on public.agent_threads(household_id, updated_at desc);

create index agent_messages_thread_created_idx
  on public.agent_messages(thread_id, created_at desc);

create index agent_messages_household_created_idx
  on public.agent_messages(household_id, created_at desc);

alter table public.agent_threads enable row level security;
alter table public.agent_messages enable row level security;

create policy "members read agent threads"
on public.agent_threads for select
to authenticated
using (public.is_household_member(household_id));

create policy "members create agent threads"
on public.agent_threads for insert
to authenticated
with check (
  public.is_household_member(household_id)
  and created_by = (select auth.uid())
);

create policy "members update agent threads"
on public.agent_threads for update
to authenticated
using (public.is_household_member(household_id))
with check (public.is_household_member(household_id));

create policy "members read agent messages"
on public.agent_messages for select
to authenticated
using (public.is_household_member(household_id));

create policy "members append agent messages"
on public.agent_messages for insert
to authenticated
with check (
  public.is_household_member(household_id)
  and (
    (role = 'user' and user_id = (select auth.uid()))
    or role = 'assistant'
  )
);

grant select, insert, update on public.agent_threads to authenticated;
grant select, insert on public.agent_messages to authenticated;

create trigger agent_threads_touch_updated_at
before update on public.agent_threads
for each row execute function public.touch_shared_item_updated_at();
