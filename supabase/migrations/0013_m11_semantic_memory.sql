create extension if not exists vector with schema extensions;

create type public.memory_source_type as enum (
  'explicit_memory',
  'plan',
  'plan_decision',
  'moment',
  'shared_item',
  'routine',
  'feedback'
);

create table public.memory_documents (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  owner_user_id uuid references auth.users(id) on delete set null,
  visibility public.memory_visibility not null default 'shared',
  source_type public.memory_source_type not null,
  source_id uuid,
  title text,
  content text not null,
  embedding extensions.vector(1536),
  embedding_model text not null default 'text-embedding-3-small',
  confidence double precision not null default 1 check (confidence between 0 and 1),
  importance double precision not null default 0.5 check (importance between 0 and 1),
  usefulness_score double precision not null default 0.5 check (usefulness_score between 0 and 1),
  retrieval_count integer not null default 0 check (retrieval_count >= 0),
  positive_feedback_count integer not null default 0 check (positive_feedback_count >= 0),
  negative_feedback_count integer not null default 0 check (negative_feedback_count >= 0),
  last_retrieved_at timestamptz,
  expires_at timestamptz,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(household_id, source_type, source_id)
);

create table public.memory_candidates (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  proposed_for_user_id uuid references auth.users(id) on delete cascade,
  kind public.memory_kind not null,
  key text not null,
  value text not null,
  visibility public.memory_visibility not null default 'shared',
  source_label text,
  source_type public.memory_source_type,
  source_id uuid,
  confidence double precision not null default 0.5 check (confidence between 0 and 1),
  status text not null default 'pending' check (status in ('pending','accepted','rejected','expired')),
  created_at timestamptz not null default now(),
  resolved_at timestamptz
);

create table public.memory_retrieval_events (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  query_fingerprint text not null,
  memory_document_id uuid not null references public.memory_documents(id) on delete cascade,
  similarity double precision not null,
  rank integer not null,
  feature text not null,
  outcome text check (outcome in ('unknown','useful','not_useful')),
  created_at timestamptz not null default now()
);

create index memory_documents_household_idx
  on public.memory_documents(household_id, source_type);

create index memory_candidates_household_status_idx
  on public.memory_candidates(household_id, status, created_at desc);

create index memory_retrieval_events_user_idx
  on public.memory_retrieval_events(user_id, created_at desc);

create index memory_documents_embedding_hnsw
  on public.memory_documents
  using hnsw (embedding vector_cosine_ops)
  where embedding is not null;

alter table public.memory_documents enable row level security;
alter table public.memory_candidates enable row level security;
alter table public.memory_retrieval_events enable row level security;

create policy "members read visible semantic memory"
on public.memory_documents for select
to authenticated
using (
  public.is_household_member(household_id)
  and (
    visibility = 'shared'
    or owner_user_id = auth.uid()
  )
  and (expires_at is null or expires_at > now())
);

create policy "members create semantic memory"
on public.memory_documents for insert
to authenticated
with check (
  public.is_household_member(household_id)
  and (
    visibility = 'shared'
    or owner_user_id = auth.uid()
  )
);

create policy "members update visible semantic memory"
on public.memory_documents for update
to authenticated
using (
  public.is_household_member(household_id)
  and (
    visibility = 'shared'
    or owner_user_id = auth.uid()
  )
)
with check (
  public.is_household_member(household_id)
  and (
    visibility = 'shared'
    or owner_user_id = auth.uid()
  )
);

create policy "members delete visible semantic memory"
on public.memory_documents for delete
to authenticated
using (
  public.is_household_member(household_id)
  and (
    visibility = 'shared'
    or owner_user_id = auth.uid()
  )
);

create policy "members read memory candidates"
on public.memory_candidates for select
to authenticated
using (
  public.is_household_member(household_id)
  and (
    proposed_for_user_id is null
    or proposed_for_user_id = auth.uid()
  )
);

create policy "members resolve memory candidates"
on public.memory_candidates for update
to authenticated
using (
  public.is_household_member(household_id)
  and (
    proposed_for_user_id is null
    or proposed_for_user_id = auth.uid()
  )
)
with check (
  public.is_household_member(household_id)
  and (
    proposed_for_user_id is null
    or proposed_for_user_id = auth.uid()
  )
);

create policy "users read own retrieval events"
on public.memory_retrieval_events for select
to authenticated
using (
  user_id = auth.uid()
  and public.is_household_member(household_id)
);

create policy "users create own retrieval events"
on public.memory_retrieval_events for insert
to authenticated
with check (
  user_id = auth.uid()
  and public.is_household_member(household_id)
);

grant select, insert, update, delete on public.memory_documents to authenticated;
grant select, update on public.memory_candidates to authenticated;
grant select, insert on public.memory_retrieval_events to authenticated;

create or replace function public.match_luvu_memories(
  target_household uuid,
  query_embedding extensions.vector(1536),
  match_threshold double precision default 0.62,
  match_count integer default 12
)
returns table (
  id uuid,
  source_type public.memory_source_type,
  source_id uuid,
  title text,
  content text,
  visibility public.memory_visibility,
  confidence double precision,
  importance double precision,
  usefulness_score double precision,
  similarity double precision,
  hybrid_score double precision,
  metadata jsonb
)
language sql
stable
security invoker
set search_path = public, extensions
as $$
  select
    md.id,
    md.source_type,
    md.source_id,
    md.title,
    md.content,
    md.visibility,
    md.confidence,
    md.importance,
    md.usefulness_score,
    1 - (md.embedding <=> query_embedding) as similarity,
    (
      (1 - (md.embedding <=> query_embedding)) * 0.62
      + md.importance * 0.16
      + md.confidence * 0.10
      + md.usefulness_score * 0.08
      + (
          case
            when md.last_retrieved_at is null then 0.04
            when md.last_retrieved_at > now() - interval '7 days' then 0.04
            when md.last_retrieved_at > now() - interval '30 days' then 0.02
            else 0
          end
        )
    ) as hybrid_score,
    md.metadata
  from public.memory_documents md
  where md.household_id = target_household
    and public.is_household_member(md.household_id)
    and (
      md.visibility = 'shared'
      or md.owner_user_id = auth.uid()
    )
    and md.embedding is not null
    and (md.expires_at is null or md.expires_at > now())
    and 1 - (md.embedding <=> query_embedding) >= match_threshold
  order by hybrid_score desc
  limit least(greatest(match_count, 1), 50);
$$;

revoke all on function public.match_luvu_memories(
  uuid,
  extensions.vector,
  double precision,
  integer
) from public, anon;

grant execute on function public.match_luvu_memories(
  uuid,
  extensions.vector,
  double precision,
  integer
) to authenticated;

create or replace function public.record_memory_retrieval(
  target_memory uuid,
  query_hash text,
  feature_name text,
  similarity_score double precision,
  result_rank integer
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
  from public.memory_documents
  where id = target_memory;

  if target_household is null
     or not public.is_household_member(target_household) then
    raise exception 'forbidden';
  end if;

  update public.memory_documents
  set
    retrieval_count = retrieval_count + 1,
    last_retrieved_at = now(),
    updated_at = now()
  where id = target_memory;

  insert into public.memory_retrieval_events(
    household_id,
    user_id,
    query_fingerprint,
    memory_document_id,
    similarity,
    rank,
    feature,
    outcome
  )
  values (
    target_household,
    auth.uid(),
    query_hash,
    target_memory,
    similarity_score,
    result_rank,
    feature_name,
    'unknown'
  );
end;
$$;

revoke all on function public.record_memory_retrieval(
  uuid, text, text, double precision, integer
) from public, anon;

grant execute on function public.record_memory_retrieval(
  uuid, text, text, double precision, integer
) to authenticated;

create or replace function public.apply_memory_feedback(
  target_memory uuid,
  useful boolean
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
  from public.memory_documents
  where id = target_memory;

  if target_household is null
     or not public.is_household_member(target_household) then
    raise exception 'forbidden';
  end if;

  update public.memory_documents
  set
    positive_feedback_count = positive_feedback_count + case when useful then 1 else 0 end,
    negative_feedback_count = negative_feedback_count + case when useful then 0 else 1 end,
    usefulness_score = greatest(
      0,
      least(
        1,
        usefulness_score + case when useful then 0.05 else -0.08 end
      )
    ),
    updated_at = now()
  where id = target_memory;
end;
$$;

revoke all on function public.apply_memory_feedback(uuid, boolean)
from public, anon;

grant execute on function public.apply_memory_feedback(uuid, boolean)
to authenticated;

create trigger memory_documents_touch_updated_at
before update on public.memory_documents
for each row execute function public.touch_shared_item_updated_at();
