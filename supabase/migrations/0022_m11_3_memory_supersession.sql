alter table public.shared_memories
  add column if not exists state text not null default 'active'
    check (state in ('active','superseded','archived')),
  add column if not exists superseded_by uuid references public.shared_memories(id) on delete set null,
  add column if not exists effective_from timestamptz not null default now(),
  add column if not exists effective_to timestamptz;

create table public.memory_conflicts (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  existing_memory_id uuid not null references public.shared_memories(id) on delete cascade,
  candidate_id uuid references public.memory_candidates(id) on delete cascade,
  proposed_kind public.memory_kind not null,
  proposed_key text not null,
  proposed_value text not null,
  status text not null default 'pending'
    check (status in ('pending','keep_existing','replace_existing','merged','dismissed')),
  resolved_by uuid references auth.users(id) on delete set null,
  resolved_at timestamptz,
  created_at timestamptz not null default now()
);

create index shared_memories_active_lookup_idx
  on public.shared_memories(household_id, kind, key)
  where state = 'active';

create index memory_conflicts_household_status_idx
  on public.memory_conflicts(household_id, status, created_at desc);

alter table public.memory_conflicts enable row level security;

create policy "members read memory conflicts"
on public.memory_conflicts for select
to authenticated
using (public.is_household_member(household_id));

create policy "members create memory conflicts"
on public.memory_conflicts for insert
to authenticated
with check (public.is_household_member(household_id));

create policy "members resolve memory conflicts"
on public.memory_conflicts for update
to authenticated
using (public.is_household_member(household_id))
with check (
  public.is_household_member(household_id)
  and (resolved_by is null or resolved_by = (select auth.uid()))
);

grant select, insert, update on public.memory_conflicts to authenticated;

create or replace function public.supersede_memory(
  old_memory uuid,
  new_memory uuid
)
returns void
language plpgsql
security invoker
set search_path = public
as $$
declare
  target_household uuid;
begin
  select household_id
  into target_household
  from public.shared_memories
  where id = old_memory;

  if target_household is null
     or not public.is_household_member(target_household) then
    raise exception 'forbidden';
  end if;

  if not exists (
    select 1
    from public.shared_memories
    where id = new_memory
      and household_id = target_household
  ) then
    raise exception 'replacement memory must belong to same household';
  end if;

  update public.shared_memories
  set
    state = 'superseded',
    superseded_by = new_memory,
    effective_to = now(),
    updated_at = now()
  where id = old_memory;

  delete from public.memory_documents
  where source_type = 'explicit_memory'
    and source_id = old_memory;
end;
$$;

revoke all on function public.supersede_memory(uuid, uuid) from public, anon;
grant execute on function public.supersede_memory(uuid, uuid) to authenticated;
