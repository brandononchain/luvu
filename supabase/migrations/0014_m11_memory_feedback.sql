alter table public.suggestion_feedback
  add column if not exists memory_document_ids uuid[] not null default '{}';

create policy "members create memory candidates"
on public.memory_candidates for insert
to authenticated
with check (
  public.is_household_member(household_id)
  and (
    proposed_for_user_id is null
    or proposed_for_user_id = auth.uid()
  )
);

grant insert on public.memory_candidates to authenticated;

create or replace function public.apply_memory_feedback_batch(
  target_memories uuid[],
  useful boolean
)
returns integer
language plpgsql
security invoker
set search_path = public
as $$
declare
  target_memory uuid;
  updated_count integer := 0;
begin
  foreach target_memory in array coalesce(target_memories, '{}'::uuid[])
  loop
    perform public.apply_memory_feedback(target_memory, useful);
    updated_count := updated_count + 1;
  end loop;

  return updated_count;
end;
$$;

revoke all on function public.apply_memory_feedback_batch(uuid[], boolean)
from public, anon;

grant execute on function public.apply_memory_feedback_batch(uuid[], boolean)
to authenticated;
