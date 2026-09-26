alter table public.agent_threads
  add column if not exists visibility text not null default 'private'
  check (visibility in ('private','shared'));

drop policy if exists "members read agent threads" on public.agent_threads;
create policy "members read accessible agent threads"
on public.agent_threads for select
to authenticated
using (
  public.is_household_member(household_id)
  and (
    visibility = 'shared'
    or created_by = (select auth.uid())
  )
);

drop policy if exists "members update agent threads" on public.agent_threads;
create policy "creators update agent threads"
on public.agent_threads for update
to authenticated
using (
  public.is_household_member(household_id)
  and created_by = (select auth.uid())
)
with check (
  public.is_household_member(household_id)
  and created_by = (select auth.uid())
);

drop policy if exists "members read agent messages" on public.agent_messages;
create policy "members read accessible agent messages"
on public.agent_messages for select
to authenticated
using (
  exists (
    select 1
    from public.agent_threads t
    where t.id = thread_id
      and public.is_household_member(t.household_id)
      and (
        t.visibility = 'shared'
        or t.created_by = (select auth.uid())
      )
  )
);

drop policy if exists "members append agent messages" on public.agent_messages;
create policy "members append accessible agent messages"
on public.agent_messages for insert
to authenticated
with check (
  exists (
    select 1
    from public.agent_threads t
    where t.id = thread_id
      and public.is_household_member(t.household_id)
      and (
        t.visibility = 'shared'
        or t.created_by = (select auth.uid())
      )
  )
  and (
    (role = 'user' and user_id = (select auth.uid()))
    or role = 'assistant'
  )
);
