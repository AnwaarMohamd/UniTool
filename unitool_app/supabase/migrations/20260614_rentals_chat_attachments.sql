-- Rental availability automation, chat attachments, and item management support.

-- Chat attachments on messages
alter table public.messages
  add column if not exists attachment_url text,
  add column if not exists attachment_type text;

alter table public.messages
  drop constraint if exists messages_status_check;

alter table public.messages
  add constraint messages_status_check check (status in ('sent', 'read'));

alter table public.messages
  drop constraint if exists messages_content_or_attachment_check;

alter table public.messages
  add constraint messages_content_or_attachment_check check (
    (content is not null and length(trim(content)) > 0)
    or attachment_url is not null
  );

-- Mark item unavailable when an active rental is created
create or replace function public.set_item_unavailable_on_rental()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.status in ('active', 'confirmed', 'paid') then
    update public.items
    set available = false
    where id = new.item_id;
  end if;
  return new;
end;
$$;

drop trigger if exists tr_rental_item_unavailable on public.rentals;
create trigger tr_rental_item_unavailable
after insert on public.rentals
for each row
execute function public.set_item_unavailable_on_rental();

-- Release items when rentals expire or are returned
create or replace function public.release_expired_rental_items()
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.rentals
  set
    status = 'completed',
    updated_at = now()
  where status in ('active', 'confirmed', 'paid')
    and end_date < current_date;

  update public.items i
  set available = true
  where i.listing_type = 'rent'
    and not exists (
      select 1
      from public.rentals r
      where r.item_id = i.id
        and r.status in ('active', 'confirmed', 'paid')
        and r.end_date >= current_date
    );
end;
$$;

-- Return a rental early and make the item available again
create or replace function public.return_rental(p_rental_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_item_id uuid;
  v_borrower_id uuid;
begin
  select item_id, borrower_id
  into v_item_id, v_borrower_id
  from public.rentals
  where id = p_rental_id;

  if v_item_id is null then
    raise exception 'Rental not found';
  end if;

  if v_borrower_id is distinct from auth.uid() then
    raise exception 'Not authorized to return this rental';
  end if;

  update public.rentals
  set
    status = 'returned',
    updated_at = now()
  where id = p_rental_id;

  update public.items
  set available = true
  where id = v_item_id;
end;
$$;

grant execute on function public.return_rental(uuid) to authenticated;
grant execute on function public.release_expired_rental_items() to authenticated;

-- Storage bucket for chat attachments
insert into storage.buckets (id, name, public)
values ('chat-attachments', 'chat-attachments', true)
on conflict (id) do nothing;

drop policy if exists "Authenticated users can upload chat attachments"
on storage.objects;
create policy "Authenticated users can upload chat attachments"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'chat-attachments'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "Anyone can read chat attachments"
on storage.objects;
create policy "Anyone can read chat attachments"
on storage.objects for select to authenticated
using (bucket_id = 'chat-attachments');

-- Schedule hourly expiry cleanup when pg_cron is available
do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.unschedule('release-expired-rentals');
    perform cron.schedule(
      'release-expired-rentals',
      '0 * * * *',
      $$select public.release_expired_rental_items();$$
    );
  end if;
exception
  when others then null;
end;
$$;
