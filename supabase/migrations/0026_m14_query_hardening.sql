create index if not exists agent_messages_user_id_idx
  on public.agent_messages(user_id);

create index if not exists agent_threads_created_by_idx
  on public.agent_threads(created_by);

create index if not exists ai_agent_runs_thread_id_idx
  on public.ai_agent_runs(thread_id);

create index if not exists memory_conflicts_candidate_id_idx
  on public.memory_conflicts(candidate_id);

create index if not exists memory_conflicts_existing_memory_id_idx
  on public.memory_conflicts(existing_memory_id);

create index if not exists memory_conflicts_resolved_by_idx
  on public.memory_conflicts(resolved_by);

create index if not exists routine_observations_user_id_idx
  on public.routine_observations(user_id);

create index if not exists routine_profiles_candidate_memory_id_idx
  on public.routine_profiles(candidate_memory_id);

create index if not exists shared_memories_superseded_by_idx
  on public.shared_memories(superseded_by);
