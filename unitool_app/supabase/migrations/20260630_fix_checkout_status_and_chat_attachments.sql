-- ============================================================
-- MIGRATION: 20260630_fix_checkout_status_and_chat_attachments.sql
-- Keeps marketplace item status stable after rent/sale checkout and
-- ensures chat attachments have the required columns/storage bucket.
-- ============================================================

-- Chat attachments on messages
alter table public.messages
  add column if not exists attachment_url text,
  add column if not exists attachment_type text;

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

-- Explicit checkout status update used by Flutter after payment succeeds.
create or replace function public.mark_item_unavailable_after_checkout(
  p_item_id uuid,
  p_rental_id uuid,
  p_transaction_type text default 'rent'
)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_rental record;
begin
  if v_user_id is null then
    return json_build_object('success', false, 'error', 'Not authenticated');
  end if;

  select *
  into v_rental
  from public.rentals
  where id = p_rental_id
    and item_id = p_item_id
    and (
      borrower_id = v_user_id
      or renter_id = v_user_id
      or owner_id = v_user_id
      or lender_id = v_user_id
    );

  if v_rental.id is null then
    return json_build_object('success', false, 'error', 'Checkout record not found');
  end if;

  update public.items
  set available = false,
      updated_at = now()
  where id = p_item_id;

  update public.rentals
  set status = coalesce(nullif(status, ''), 'active'),
      transaction_type = coalesce(nullif(p_transaction_type, ''), transaction_type, 'rent'),
      updated_at = now()
  where id = p_rental_id;

  return json_build_object(
    'success', true,
    'item_id', p_item_id,
    'rental_id', p_rental_id,
    'transaction_type', p_transaction_type
  );
end;
$$;

grant execute on function public.mark_item_unavailable_after_checkout(uuid, uuid, text)
to authenticated;

-- Trigger safeguard: every active rent/sale checkout makes the item unavailable.
create or replace function public.set_item_unavailable_on_rental()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.status in ('active', 'confirmed', 'paid', 'completed')
     or new.transaction_type = 'sale' then
    update public.items
    set available = false,
        updated_at = now()
    where id = new.item_id;
  end if;

  return new;
end;
$$;

drop trigger if exists tr_rental_item_unavailable on public.rentals;
create trigger tr_rental_item_unavailable
after insert or update of status, transaction_type on public.rentals
for each row
execute function public.set_item_unavailable_on_rental();

-- Rentals return to available only after their active period ends.
-- Sale items remain unavailable forever.
create or replace function public.release_expired_rental_items()
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.rentals
  set status = 'completed',
      updated_at = now()
  where status in ('active', 'confirmed', 'paid')
    and coalesce(transaction_type, 'rent') = 'rent'
    and end_date < current_date;

  update public.items i
  set available = true,
      updated_at = now()
  where i.listing_type = 'rent'
    and not exists (
      select 1
      from public.rentals r
      where r.item_id = i.id
        and coalesce(r.transaction_type, 'rent') = 'rent'
        and r.status in ('active', 'confirmed', 'paid')
        and r.end_date >= current_date
    );

  update public.items i
  set available = false,
      updated_at = now()
  where i.listing_type = 'sale'
    and exists (
      select 1
      from public.rentals r
      where r.item_id = i.id
        and r.transaction_type = 'sale'
        and r.status in ('active', 'confirmed', 'paid', 'completed')
    );
end;
$$;

grant execute on function public.release_expired_rental_items() to authenticated;

-- ============================================================
-- END OF MIGRATION
-- ============================================================
