-- Minimize the unauthenticated Data API surface.
-- luvu is an authenticated product; anon keeps schema usage but no direct
-- privileges on application tables/functions.

revoke all privileges on all tables in schema public from anon;
revoke all privileges on all sequences in schema public from anon;
revoke execute on all functions in schema public from anon;
revoke execute on all functions in schema public from public;

-- Preserve the authenticated RPC surface after revoking PUBLIC execute.
grant execute on function public.is_household_member(uuid) to authenticated;
grant execute on function public.create_household_with_invite(text) to authenticated;
grant execute on function public.accept_household_invite(text, text) to authenticated;
grant execute on function public.current_household_id() to authenticated;
grant execute on function public.get_or_create_household_invite() to authenticated;
grant execute on function public.leave_household() to authenticated;
grant execute on function public.consume_ai_request(uuid, text, integer) to authenticated;
grant execute on function public.match_luvu_memories(uuid, extensions.vector, double precision, integer) to authenticated;
grant execute on function public.record_memory_retrieval(uuid, text, text, double precision, integer) to authenticated;
grant execute on function public.apply_memory_feedback(uuid, boolean) to authenticated;
grant execute on function public.apply_memory_feedback_batch(uuid[], boolean) to authenticated;

-- Make future raw-SQL objects opt-in for unauthenticated Data API access.
alter default privileges for role postgres in schema public
  revoke select, insert, update, delete on tables from anon;

alter default privileges for role postgres in schema public
  revoke usage, select on sequences from anon;

alter default privileges for role postgres in schema public
  revoke execute on functions from anon;

alter default privileges for role postgres in schema public
  revoke execute on functions from public;
