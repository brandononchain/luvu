alter table public.shared_items
  add column if not exists plan_id uuid references public.plans(id) on delete set null,
  add column if not exists response_text text,
  add column if not exists response_user_id uuid references auth.users(id) on delete set null,
  add column if not exists response_at timestamptz,
  add column if not exists preparation_minutes integer not null default 0 check (preparation_minutes >= 0),
  add column if not exists travel_minutes integer not null default 0 check (travel_minutes >= 0),
  add column if not exists target_arrival_at timestamptz;

create index if not exists shared_items_plan_id_idx
  on public.shared_items(plan_id)
  where plan_id is not null;

create index if not exists shared_items_response_at_idx
  on public.shared_items(household_id, response_at desc)
  where response_at is not null;
