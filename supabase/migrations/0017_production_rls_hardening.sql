-- Production hardening after the full M0-M11 schema is installed.
-- Tightens exposed RLS roles, optimizes auth checks, locks trigger helpers,
-- and adds covering indexes for foreign-key access paths.

-- Every application table in public is API-exposed, so keep RLS explicit.
alter table public.households enable row level security;
alter table public.household_members enable row level security;
alter table public.household_invites enable row level security;
alter table public.shared_items enable row level security;
alter table public.ai_extractions enable row level security;
alter table public.plans enable row level security;
alter table public.plan_items enable row level security;
alter table public.shared_memories enable row level security;
alter table public.moments enable row level security;
alter table public.plan_decisions enable row level security;
alter table public.household_settings enable row level security;
alter table public.device_registrations enable row level security;
alter table public.mutation_receipts enable row level security;
alter table public.audit_events enable row level security;
alter table public.suggestion_feedback enable row level security;
alter table public.ai_request_log enable row level security;
alter table public.memory_documents enable row level security;
alter table public.memory_candidates enable row level security;
alter table public.memory_retrieval_events enable row level security;

-- Early policies were created without an explicit role. Restrict them to signed-in users.
drop policy if exists "members can read household" on public.households;
create policy "members can read household"
on public.households for select
to authenticated
using (public.is_household_member(id));

drop policy if exists "members can read household members" on public.household_members;
create policy "members can read household members"
on public.household_members for select
to authenticated
using (public.is_household_member(household_id));

drop policy if exists "members can read their household invites" on public.household_invites;
create policy "members can read their household invites"
on public.household_invites for select
to authenticated
using (public.is_household_member(household_id));

drop policy if exists "members can read shared items" on public.shared_items;
create policy "members can read shared items"
on public.shared_items for select
to authenticated
using (public.is_household_member(household_id));

drop policy if exists "members can create shared items" on public.shared_items;
create policy "members can create shared items"
on public.shared_items for insert
to authenticated
with check (
  public.is_household_member(household_id)
  and created_by = (select auth.uid())
);

drop policy if exists "members can update shared items" on public.shared_items;
create policy "members can update shared items"
on public.shared_items for update
to authenticated
using (public.is_household_member(household_id))
with check (public.is_household_member(household_id));

drop policy if exists "members can read extractions" on public.ai_extractions;
create policy "members can read extractions"
on public.ai_extractions for select
to authenticated
using (public.is_household_member(household_id));

drop policy if exists "members can create extractions" on public.ai_extractions;
create policy "members can create extractions"
on public.ai_extractions for insert
to authenticated
with check (
  public.is_household_member(household_id)
  and requested_by = (select auth.uid())
);

-- Optimize policies that compare against auth.uid().
drop policy if exists "members manage household settings" on public.household_settings;
create policy "members manage household settings"
on public.household_settings for all
to authenticated
using (public.is_household_member(household_id))
with check (
  public.is_household_member(household_id)
  and updated_by = (select auth.uid())
);

drop policy if exists "users manage own device registrations" on public.device_registrations;
create policy "users manage own device registrations"
on public.device_registrations for all
to authenticated
using (
  user_id = (select auth.uid())
  and public.is_household_member(household_id)
)
with check (
  user_id = (select auth.uid())
  and public.is_household_member(household_id)
);

drop policy if exists "users read own mutation receipts" on public.mutation_receipts;
create policy "users read own mutation receipts"
on public.mutation_receipts for select
to authenticated
using (
  user_id = (select auth.uid())
  and public.is_household_member(household_id)
);

drop policy if exists "users create own mutation receipts" on public.mutation_receipts;
create policy "users create own mutation receipts"
on public.mutation_receipts for insert
to authenticated
with check (
  user_id = (select auth.uid())
  and public.is_household_member(household_id)
);

drop policy if exists "users manage own suggestion feedback" on public.suggestion_feedback;
create policy "users manage own suggestion feedback"
on public.suggestion_feedback for all
to authenticated
using (
  user_id = (select auth.uid())
  and public.is_household_member(household_id)
)
with check (
  user_id = (select auth.uid())
  and public.is_household_member(household_id)
);

drop policy if exists "users read own ai usage" on public.ai_request_log;
create policy "users read own ai usage"
on public.ai_request_log for select
to authenticated
using (
  user_id = (select auth.uid())
  and public.is_household_member(household_id)
);

drop policy if exists "users create own ai usage" on public.ai_request_log;
create policy "users create own ai usage"
on public.ai_request_log for insert
to authenticated
with check (
  user_id = (select auth.uid())
  and public.is_household_member(household_id)
);

drop policy if exists "members create memories" on public.shared_memories;
create policy "members create memories"
on public.shared_memories for insert
to authenticated
with check (
  public.is_household_member(household_id)
  and created_by = (select auth.uid())
);

drop policy if exists "members read visible memories" on public.shared_memories;
create policy "members read visible memories"
on public.shared_memories for select
to authenticated
using (
  public.is_household_member(household_id)
  and (
    visibility = 'shared'
    or created_by = (select auth.uid())
  )
);

drop policy if exists "members update shared or own private memories" on public.shared_memories;
create policy "members update shared or own private memories"
on public.shared_memories for update
to authenticated
using (
  public.is_household_member(household_id)
  and (
    visibility = 'shared'
    or created_by = (select auth.uid())
  )
)
with check (
  public.is_household_member(household_id)
  and (
    visibility = 'shared'
    or created_by = (select auth.uid())
  )
);

drop policy if exists "members delete shared or own private memories" on public.shared_memories;
create policy "members delete shared or own private memories"
on public.shared_memories for delete
to authenticated
using (
  public.is_household_member(household_id)
  and (
    visibility = 'shared'
    or created_by = (select auth.uid())
  )
);

drop policy if exists "members create moments" on public.moments;
create policy "members create moments"
on public.moments for insert
to authenticated
with check (
  public.is_household_member(household_id)
  and created_by = (select auth.uid())
);

drop policy if exists "members read visible semantic memory" on public.memory_documents;
create policy "members read visible semantic memory"
on public.memory_documents for select
to authenticated
using (
  public.is_household_member(household_id)
  and (
    visibility = 'shared'
    or owner_user_id = (select auth.uid())
  )
  and (expires_at is null or expires_at > now())
);

drop policy if exists "members create semantic memory" on public.memory_documents;
create policy "members create semantic memory"
on public.memory_documents for insert
to authenticated
with check (
  public.is_household_member(household_id)
  and (
    visibility = 'shared'
    or owner_user_id = (select auth.uid())
  )
);

drop policy if exists "members update visible semantic memory" on public.memory_documents;
create policy "members update visible semantic memory"
on public.memory_documents for update
to authenticated
using (
  public.is_household_member(household_id)
  and (
    visibility = 'shared'
    or owner_user_id = (select auth.uid())
  )
)
with check (
  public.is_household_member(household_id)
  and (
    visibility = 'shared'
    or owner_user_id = (select auth.uid())
  )
);

drop policy if exists "members delete visible semantic memory" on public.memory_documents;
create policy "members delete visible semantic memory"
on public.memory_documents for delete
to authenticated
using (
  public.is_household_member(household_id)
  and (
    visibility = 'shared'
    or owner_user_id = (select auth.uid())
  )
);

drop policy if exists "members read memory candidates" on public.memory_candidates;
create policy "members read memory candidates"
on public.memory_candidates for select
to authenticated
using (
  public.is_household_member(household_id)
  and (
    proposed_for_user_id is null
    or proposed_for_user_id = (select auth.uid())
  )
);

drop policy if exists "members create memory candidates" on public.memory_candidates;
create policy "members create memory candidates"
on public.memory_candidates for insert
to authenticated
with check (
  public.is_household_member(household_id)
  and (
    proposed_for_user_id is null
    or proposed_for_user_id = (select auth.uid())
  )
);

drop policy if exists "members resolve memory candidates" on public.memory_candidates;
create policy "members resolve memory candidates"
on public.memory_candidates for update
to authenticated
using (
  public.is_household_member(household_id)
  and (
    proposed_for_user_id is null
    or proposed_for_user_id = (select auth.uid())
  )
)
with check (
  public.is_household_member(household_id)
  and (
    proposed_for_user_id is null
    or proposed_for_user_id = (select auth.uid())
  )
);

drop policy if exists "users read own retrieval events" on public.memory_retrieval_events;
create policy "users read own retrieval events"
on public.memory_retrieval_events for select
to authenticated
using (
  user_id = (select auth.uid())
  and public.is_household_member(household_id)
);

drop policy if exists "users create own retrieval events" on public.memory_retrieval_events;
create policy "users create own retrieval events"
on public.memory_retrieval_events for insert
to authenticated
with check (
  user_id = (select auth.uid())
  and public.is_household_member(household_id)
);

-- Optimize Storage policies while preserving the household-folder boundary.
drop policy if exists "household members read moment assets" on storage.objects;
create policy "household members read moment assets"
on storage.objects for select
to authenticated
using (
  bucket_id = 'moments'
  and exists (
    select 1
    from public.household_members hm
    where hm.user_id = (select auth.uid())
      and hm.household_id::text = (storage.foldername(name))[1]
  )
);

drop policy if exists "household members upload moment assets" on storage.objects;
create policy "household members upload moment assets"
on storage.objects for insert
to authenticated
with check (
  bucket_id = 'moments'
  and exists (
    select 1
    from public.household_members hm
    where hm.user_id = (select auth.uid())
      and hm.household_id::text = (storage.foldername(name))[1]
  )
);

drop policy if exists "uploaders update moment assets" on storage.objects;
create policy "uploaders update moment assets"
on storage.objects for update
to authenticated
using (
  bucket_id = 'moments'
  and owner_id = (select auth.uid())::text
)
with check (
  bucket_id = 'moments'
  and owner_id = (select auth.uid())::text
);

drop policy if exists "uploaders delete moment assets" on storage.objects;
create policy "uploaders delete moment assets"
on storage.objects for delete
to authenticated
using (
  bucket_id = 'moments'
  and owner_id = (select auth.uid())::text
);

-- Trigger helpers should not be callable as public RPCs.
alter function public.touch_shared_item_updated_at() set search_path = public;
revoke all on function public.touch_shared_item_updated_at() from public, anon, authenticated;
revoke all on function public.prune_unretained_ai_source_text() from public, anon, authenticated;

-- Reassert the intentional authenticated-only SECURITY DEFINER API boundary.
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

-- Foreign-key indexes. These support joins, cascades, RLS lookups, and cleanup paths.
create index if not exists ai_extractions_household_id_idx on public.ai_extractions(household_id);
create index if not exists ai_extractions_requested_by_idx on public.ai_extractions(requested_by);
create index if not exists ai_request_log_household_id_idx on public.ai_request_log(household_id);
create index if not exists audit_events_actor_user_id_idx on public.audit_events(actor_user_id);
create index if not exists audit_events_household_id_idx on public.audit_events(household_id);
create index if not exists device_registrations_household_id_idx on public.device_registrations(household_id);
create index if not exists household_invites_accepted_by_idx on public.household_invites(accepted_by);
create index if not exists household_invites_created_by_idx on public.household_invites(created_by);
create index if not exists household_invites_household_id_idx on public.household_invites(household_id);
create index if not exists household_members_user_id_idx on public.household_members(user_id);
create index if not exists household_settings_updated_by_idx on public.household_settings(updated_by);
create index if not exists memory_candidates_proposed_for_user_id_idx on public.memory_candidates(proposed_for_user_id);
create index if not exists memory_documents_owner_user_id_idx on public.memory_documents(owner_user_id);
create index if not exists memory_retrieval_events_household_id_idx on public.memory_retrieval_events(household_id);
create index if not exists memory_retrieval_events_memory_document_id_idx on public.memory_retrieval_events(memory_document_id);
create index if not exists moments_created_by_idx on public.moments(created_by);
create index if not exists moments_related_plan_id_idx on public.moments(related_plan_id);
create index if not exists mutation_receipts_household_id_idx on public.mutation_receipts(household_id);
create index if not exists mutation_receipts_user_id_idx on public.mutation_receipts(user_id);
create index if not exists plan_decisions_created_by_idx on public.plan_decisions(created_by);
create index if not exists plan_decisions_household_id_idx on public.plan_decisions(household_id);
create index if not exists plan_decisions_plan_id_idx on public.plan_decisions(plan_id);
create index if not exists plan_items_assignee_user_id_idx on public.plan_items(assignee_user_id);
create index if not exists plan_items_created_by_idx on public.plan_items(created_by);
create index if not exists plan_items_household_id_idx on public.plan_items(household_id);
create index if not exists plans_created_by_idx on public.plans(created_by);
create index if not exists shared_items_assignee_user_id_idx on public.shared_items(assignee_user_id);
create index if not exists shared_items_created_by_idx on public.shared_items(created_by);
create index if not exists shared_items_response_user_id_idx on public.shared_items(response_user_id);
create index if not exists shared_memories_created_by_idx on public.shared_memories(created_by);
create index if not exists suggestion_feedback_household_id_idx on public.suggestion_feedback(household_id);
