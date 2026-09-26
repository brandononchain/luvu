create extension if not exists "pgcrypto";

create type public.shared_item_kind as enum ('do', 'be', 'plan', 'remember', 'ask');
create type public.shared_item_status as enum ('proposed', 'active', 'completed', 'snoozed', 'archived');
create type public.assignee_kind as enum ('member', 'together', 'unassigned');

create table public.households (
  id uuid primary key default gen_random_uuid(),
  name text,
  created_at timestamptz not null default now()
);

create table public.household_members (
  household_id uuid not null references public.households(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  display_name text not null,
  joined_at timestamptz not null default now(),
  primary key (household_id, user_id)
);

create table public.shared_items (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  kind public.shared_item_kind not null,
  title text not null,
  notes text,
  status public.shared_item_status not null default 'active',
  assignee_type public.assignee_kind not null default 'unassigned',
  assignee_user_id uuid references auth.users(id) on delete set null,
  due_at timestamptz,
  starts_at timestamptz,
  location_name text,
  created_by uuid not null references auth.users(id),
  completed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint member_assignment_requires_user check (
    (assignee_type = 'member' and assignee_user_id is not null)
    or (assignee_type <> 'member' and assignee_user_id is null)
  )
);

create table public.ai_extractions (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  requested_by uuid not null references auth.users(id),
  source_text text,
  proposal jsonb not null,
  model text,
  confirmed_at timestamptz,
  created_at timestamptz not null default now()
);

create index shared_items_household_status_idx
  on public.shared_items (household_id, status);

create index shared_items_due_at_idx
  on public.shared_items (household_id, due_at)
  where due_at is not null;

alter table public.households enable row level security;
alter table public.household_members enable row level security;
alter table public.shared_items enable row level security;
alter table public.ai_extractions enable row level security;

create or replace function public.is_household_member(target_household uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.household_members hm
    where hm.household_id = target_household
      and hm.user_id = auth.uid()
  );
$$;

create policy "members can read household"
on public.households for select
using (public.is_household_member(id));

create policy "members can read household members"
on public.household_members for select
using (public.is_household_member(household_id));

create policy "members can read shared items"
on public.shared_items for select
using (public.is_household_member(household_id));

create policy "members can create shared items"
on public.shared_items for insert
with check (
  public.is_household_member(household_id)
  and created_by = auth.uid()
);

create policy "members can update shared items"
on public.shared_items for update
using (public.is_household_member(household_id))
with check (public.is_household_member(household_id));

create policy "members can read extractions"
on public.ai_extractions for select
using (public.is_household_member(household_id));

create policy "members can create extractions"
on public.ai_extractions for insert
with check (
  public.is_household_member(household_id)
  and requested_by = auth.uid()
);
