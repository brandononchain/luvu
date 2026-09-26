create table public.household_invites (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  code text not null unique,
  created_by uuid not null references auth.users(id) on delete cascade,
  expires_at timestamptz not null default (now() + interval '24 hours'),
  accepted_by uuid references auth.users(id) on delete set null,
  accepted_at timestamptz,
  created_at timestamptz not null default now(),
  constraint invite_acceptance_consistent check (
    (accepted_by is null and accepted_at is null)
    or (accepted_by is not null and accepted_at is not null)
  )
);

create index household_invites_code_idx
  on public.household_invites(code);

alter table public.household_invites enable row level security;

create policy "members can read their household invites"
on public.household_invites for select
using (public.is_household_member(household_id));

create or replace function public.create_household_with_invite(
  display_name text
)
returns table (
  household_id uuid,
  invite_code text,
  expires_at timestamptz
)
language plpgsql
security definer
set search_path = public
as $$
declare
  new_household uuid;
  new_code text;
  new_expiry timestamptz := now() + interval '24 hours';
begin
  if auth.uid() is null then
    raise exception 'authentication required';
  end if;

  if exists (
    select 1
    from public.household_members
    where user_id = auth.uid()
  ) then
    raise exception 'user already belongs to a household';
  end if;

  new_code := upper(substr(encode(gen_random_bytes(6), 'hex'), 1, 8));

  insert into public.households(name)
  values ('Our luvu')
  returning id into new_household;

  insert into public.household_members(household_id, user_id, display_name)
  values (new_household, auth.uid(), coalesce(nullif(trim(display_name), ''), 'Me'));

  insert into public.household_invites(
    household_id,
    code,
    created_by,
    expires_at
  )
  values (
    new_household,
    new_code,
    auth.uid(),
    new_expiry
  );

  return query select new_household, new_code, new_expiry;
end;
$$;

create or replace function public.accept_household_invite(
  invite_code text,
  display_name text
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  invite_row public.household_invites%rowtype;
  member_count integer;
begin
  if auth.uid() is null then
    raise exception 'authentication required';
  end if;

  if exists (
    select 1
    from public.household_members
    where user_id = auth.uid()
  ) then
    raise exception 'user already belongs to a household';
  end if;

  select *
  into invite_row
  from public.household_invites
  where code = upper(trim(invite_code))
  for update;

  if invite_row.id is null then
    raise exception 'invite not found';
  end if;

  if invite_row.accepted_at is not null then
    raise exception 'invite already used';
  end if;

  if invite_row.expires_at <= now() then
    raise exception 'invite expired';
  end if;

  if invite_row.created_by = auth.uid() then
    raise exception 'cannot accept your own invite';
  end if;

  select count(*)
  into member_count
  from public.household_members
  where household_id = invite_row.household_id;

  if member_count >= 2 then
    raise exception 'household is already paired';
  end if;

  insert into public.household_members(household_id, user_id, display_name)
  values (
    invite_row.household_id,
    auth.uid(),
    coalesce(nullif(trim(display_name), ''), 'Partner')
  );

  update public.household_invites
  set accepted_by = auth.uid(),
      accepted_at = now()
  where id = invite_row.id;

  return invite_row.household_id;
end;
$$;

create or replace function public.current_household_id()
returns uuid
language sql
stable
security definer
set search_path = public
as $$
  select household_id
  from public.household_members
  where user_id = auth.uid()
  limit 1;
$$;

create or replace function public.touch_shared_item_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger shared_items_touch_updated_at
before update on public.shared_items
for each row execute function public.touch_shared_item_updated_at();

alter publication supabase_realtime add table public.shared_items;
alter publication supabase_realtime add table public.household_members;

grant execute on function public.create_household_with_invite(text) to authenticated;
grant execute on function public.accept_household_invite(text, text) to authenticated;
grant execute on function public.current_household_id() to authenticated;
