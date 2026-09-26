-- Preserve genuinely shared household content when a user deletes their account.
-- Creator provenance becomes null rather than being falsely reassigned to the remaining partner.

alter table public.shared_items drop constraint if exists shared_items_created_by_fkey;
alter table public.shared_items alter column created_by drop not null;
alter table public.shared_items
  add constraint shared_items_created_by_fkey
  foreign key (created_by) references auth.users(id) on delete set null;

alter table public.plans drop constraint if exists plans_created_by_fkey;
alter table public.plans alter column created_by drop not null;
alter table public.plans
  add constraint plans_created_by_fkey
  foreign key (created_by) references auth.users(id) on delete set null;

alter table public.plan_items drop constraint if exists plan_items_created_by_fkey;
alter table public.plan_items alter column created_by drop not null;
alter table public.plan_items
  add constraint plan_items_created_by_fkey
  foreign key (created_by) references auth.users(id) on delete set null;

alter table public.shared_memories drop constraint if exists shared_memories_created_by_fkey;
alter table public.shared_memories alter column created_by drop not null;
alter table public.shared_memories
  add constraint shared_memories_created_by_fkey
  foreign key (created_by) references auth.users(id) on delete set null;

alter table public.moments drop constraint if exists moments_created_by_fkey;
alter table public.moments alter column created_by drop not null;
alter table public.moments
  add constraint moments_created_by_fkey
  foreign key (created_by) references auth.users(id) on delete set null;

alter table public.plan_decisions drop constraint if exists plan_decisions_created_by_fkey;
alter table public.plan_decisions alter column created_by drop not null;
alter table public.plan_decisions
  add constraint plan_decisions_created_by_fkey
  foreign key (created_by) references auth.users(id) on delete set null;

alter table public.ai_extractions drop constraint if exists ai_extractions_requested_by_fkey;
alter table public.ai_extractions alter column requested_by drop not null;
alter table public.ai_extractions
  add constraint ai_extractions_requested_by_fkey
  foreign key (requested_by) references auth.users(id) on delete set null;

alter table public.household_settings drop constraint if exists household_settings_updated_by_fkey;
alter table public.household_settings alter column updated_by drop not null;
alter table public.household_settings
  add constraint household_settings_updated_by_fkey
  foreign key (updated_by) references auth.users(id) on delete set null;

-- Shared moments are household content. Creation must still identify the actor,
-- while existing household members may update/delete a shared moment.
drop policy if exists "members manage moments" on public.moments;

create policy "members read moments"
on public.moments for select
to authenticated
using (public.is_household_member(household_id));

create policy "members create moments"
on public.moments for insert
to authenticated
with check (
  public.is_household_member(household_id)
  and created_by = auth.uid()
);

create policy "members update moments"
on public.moments for update
to authenticated
using (public.is_household_member(household_id))
with check (public.is_household_member(household_id));

create policy "members delete moments"
on public.moments for delete
to authenticated
using (public.is_household_member(household_id));

-- Shared memories remain editable by either partner. Private memories remain creator-only.
drop policy if exists "creators update memories" on public.shared_memories;
drop policy if exists "creators delete memories" on public.shared_memories;

create policy "members update shared or own private memories"
on public.shared_memories for update
to authenticated
using (
  public.is_household_member(household_id)
  and (
    visibility = 'shared'
    or created_by = auth.uid()
  )
)
with check (
  public.is_household_member(household_id)
  and (
    visibility = 'shared'
    or created_by = auth.uid()
  )
);

create policy "members delete shared or own private memories"
on public.shared_memories for delete
to authenticated
using (
  public.is_household_member(household_id)
  and (
    visibility = 'shared'
    or created_by = auth.uid()
  )
);
