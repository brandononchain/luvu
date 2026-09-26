create type public.suggestion_feedback_status as enum ('dismissed', 'accepted');

create table public.suggestion_feedback (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  suggestion_kind text not null,
  suggestion_fingerprint text not null,
  status public.suggestion_feedback_status not null,
  created_at timestamptz not null default now(),
  unique(user_id, suggestion_fingerprint)
);

alter table public.suggestion_feedback enable row level security;

create policy "users manage own suggestion feedback"
on public.suggestion_feedback for all
to authenticated
using (
  user_id = auth.uid()
  and public.is_household_member(household_id)
)
with check (
  user_id = auth.uid()
  and public.is_household_member(household_id)
);

grant select, insert, update, delete on public.suggestion_feedback to authenticated;
