alter table public.memory_candidates
  add column if not exists importance double precision not null default 0.5
  check (importance between 0 and 1);

alter table public.memory_candidates
  add constraint memory_candidates_source_content_unique
  unique (household_id, source_type, source_id, key, value);
