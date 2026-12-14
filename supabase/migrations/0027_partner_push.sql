-- Partner push notifications: when someone adds a shared item, tell the
-- other person's devices (and wake them to refresh their luvu calendar).

alter table public.shared_items
  add column if not exists partner_notified_at timestamptz;

create or replace function public.notify_partner_on_shared_item()
returns trigger
language plpgsql
security definer
set search_path = public, extensions
as $$
begin
  perform net.http_post(
    url := 'https://efahmncbcfwqdoruubrl.supabase.co/functions/v1/notify-partner',
    headers := jsonb_build_object('Content-Type', 'application/json'),
    body := jsonb_build_object('item_id', new.id),
    timeout_milliseconds := 5000
  );
  return new;
exception when others then
  -- Never block a write because a notification couldn't be queued.
  raise warning 'notify_partner_on_shared_item failed: %', sqlerrm;
  return new;
end;
$$;

revoke all on function public.notify_partner_on_shared_item() from public, anon, authenticated;

drop trigger if exists shared_items_notify_partner on public.shared_items;
create trigger shared_items_notify_partner
  after insert on public.shared_items
  for each row
  when (new.created_by is not null)
  execute function public.notify_partner_on_shared_item();
