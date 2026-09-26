create type public.plan_status as enum ('active', 'completed', 'archived');
create type public.memory_kind as enum ('person', 'place', 'preference', 'routine', 'decision', 'fact');
create type public.memory_visibility as enum ('shared', 'privateToCreator');
create type public.moment_kind as enum ('note', 'photo', 'milestone', 'recap');

create table public.plans (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  title text not null,
  notes text,
  starts_at timestamptz,
  ends_at timestamptz,
  location_name text,
  status public.plan_status not null default 'active',
  preparation_minutes integer not null default 0 check (preparation_minutes >= 0),
  travel_minutes integer not null default 0 check (travel_minutes >= 0),
  target_arrival_at timestamptz,
  calendar_event_id text,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.plan_items (
  id uuid primary key default gen_random_uuid(),
  plan_id uuid not null references public.plans(id) on delete cascade,
  household_id uuid not null references public.households(id) on delete cascade,
  title text not null,
  completed_at timestamptz,
  due_at timestamptz,
  assignee_type public.assignee_kind not null default 'unassigned',
  assignee_user_id uuid references auth.users(id) on delete set null,
  sort_order integer not null default 0,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint plan_item_member_assignment_requires_user check (
    (assignee_type = 'member' and assignee_user_id is not null)
    or (assignee_type <> 'member' and assignee_user_id is null)
  )
);

create table public.shared_memories (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  kind public.memory_kind not null,
  key text not null,
  value text not null,
  visibility public.memory_visibility not null default 'shared',
  source_label text,
  confidence double precision not null default 1 check (confidence between 0 and 1),
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.moments (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  kind public.moment_kind not null,
  title text,
  body text,
  asset_path text,
  happened_at timestamptz not null default now(),
  related_plan_id uuid references public.plans(id) on delete set null,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now()
);

create table public.plan_decisions (
  id uuid primary key default gen_random_uuid(),
  plan_id uuid not null references public.plans(id) on delete cascade,
  household_id uuid not null references public.households(id) on delete cascade,
  question text not null,
  decision text,
  decided_at timestamptz,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now()
);

create index plans_household_status_idx on public.plans(household_id, status);
create index plan_items_plan_sort_idx on public.plan_items(plan_id, sort_order);
create index shared_memories_household_kind_idx on public.shared_memories(household_id, kind);
create index moments_household_happened_idx on public.moments(household_id, happened_at desc);

alter table public.plans enable row level security;
alter table public.plan_items enable row level security;
alter table public.shared_memories enable row level security;
alter table public.moments enable row level security;
alter table public.plan_decisions enable row level security;

create policy "members manage plans"
on public.plans for all
to authenticated
using (public.is_household_member(household_id))
with check (public.is_household_member(household_id));

create policy "members manage plan items"
on public.plan_items for all
to authenticated
using (public.is_household_member(household_id))
with check (public.is_household_member(household_id));

create policy "members read visible memories"
on public.shared_memories for select
to authenticated
using (
  public.is_household_member(household_id)
  and (
    visibility = 'shared'
    or created_by = auth.uid()
  )
);

create policy "members create memories"
on public.shared_memories for insert
to authenticated
with check (
  public.is_household_member(household_id)
  and created_by = auth.uid()
);

create policy "creators update memories"
on public.shared_memories for update
to authenticated
using (
  public.is_household_member(household_id)
  and created_by = auth.uid()
)
with check (
  public.is_household_member(household_id)
  and created_by = auth.uid()
);

create policy "creators delete memories"
on public.shared_memories for delete
to authenticated
using (
  public.is_household_member(household_id)
  and created_by = auth.uid()
);

create policy "members manage moments"
on public.moments for all
to authenticated
using (public.is_household_member(household_id))
with check (
  public.is_household_member(household_id)
  and created_by = auth.uid()
);

create policy "members manage plan decisions"
on public.plan_decisions for all
to authenticated
using (public.is_household_member(household_id))
with check (public.is_household_member(household_id));

grant select, insert, update, delete on public.plans to authenticated;
grant select, insert, update, delete on public.plan_items to authenticated;
grant select, insert, update, delete on public.shared_memories to authenticated;
grant select, insert, update, delete on public.moments to authenticated;
grant select, insert, update, delete on public.plan_decisions to authenticated;

alter publication supabase_realtime add table public.plans;
alter publication supabase_realtime add table public.plan_items;
alter publication supabase_realtime add table public.shared_memories;
alter publication supabase_realtime add table public.moments;

alter table public.plans replica identity full;
alter table public.plan_items replica identity full;
alter table public.shared_memories replica identity full;
alter table public.moments replica identity full;

create trigger plans_touch_updated_at
before update on public.plans
for each row execute function public.touch_shared_item_updated_at();

create trigger plan_items_touch_updated_at
before update on public.plan_items
for each row execute function public.touch_shared_item_updated_at();

create trigger shared_memories_touch_updated_at
before update on public.shared_memories
for each row execute function public.touch_shared_item_updated_at();
