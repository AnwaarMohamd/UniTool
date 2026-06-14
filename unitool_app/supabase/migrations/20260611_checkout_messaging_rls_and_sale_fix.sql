-- Repair checkout/messaging policies and sale listing compatibility.
-- Run this in Supabase SQL Editor if the hosted database was created before
-- the messaging marketplace migration was applied.

create extension if not exists pgcrypto;

alter table public.items
  add column if not exists listing_type text not null default 'rent',
  add column if not exists quantity integer not null default 1,
  add column if not exists available boolean not null default true;

create table if not exists public.purchases (
  id uuid primary key default gen_random_uuid(),
  item_id uuid not null references public.items(id) on delete cascade,
  buyer_id uuid not null references public.profiles(id) on delete cascade,
  seller_id uuid not null references public.profiles(id) on delete cascade,
  price numeric not null,
  total_price numeric,
  status text not null default 'completed',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.conversations (
  id uuid primary key default gen_random_uuid()
);

alter table public.conversations
  add column if not exists item_id uuid references public.items(id) on delete set null,
  add column if not exists rental_id uuid references public.rentals(id) on delete set null,
  add column if not exists purchase_id uuid references public.purchases(id) on delete set null,
  add column if not exists created_at timestamptz not null default now(),
  add column if not exists updated_at timestamptz not null default now();

alter table public.notifications
  add column if not exists purchase_id uuid references public.purchases(id) on delete set null,
  add column if not exists conversation_id uuid references public.conversations(id) on delete cascade;

alter table public.items
  alter column rental_period drop not null,
  alter column deposit drop not null;

alter table public.items
  drop constraint if exists items_listing_type_check;

alter table public.items
  add constraint items_listing_type_check
  check (listing_type in ('rent', 'sale'));

alter table public.conversations enable row level security;
alter table public.conversation_participants enable row level security;
alter table public.messages enable row level security;
alter table public.notifications enable row level security;

create index if not exists idx_conversations_item
  on public.conversations(item_id);
create index if not exists idx_conversations_rental
  on public.conversations(rental_id);
create index if not exists idx_conversations_purchase
  on public.conversations(purchase_id);
create index if not exists idx_notifications_conversation
  on public.notifications(conversation_id);

drop policy if exists "Authenticated users can create conversations" on public.conversations;
create policy "Authenticated users can create conversations"
on public.conversations for insert to authenticated
with check (true);

drop policy if exists "Participants can read conversations" on public.conversations;
create policy "Participants can read conversations"
on public.conversations for select to authenticated
using (
  exists (
    select 1
    from public.conversation_participants cp
    where cp.conversation_id = conversations.id
      and cp.user_id = auth.uid()
  )
);

drop policy if exists "Participants can update conversations" on public.conversations;
create policy "Participants can update conversations"
on public.conversations for update to authenticated
using (
  exists (
    select 1
    from public.conversation_participants cp
    where cp.conversation_id = conversations.id
      and cp.user_id = auth.uid()
  )
)
with check (
  exists (
    select 1
    from public.conversation_participants cp
    where cp.conversation_id = conversations.id
      and cp.user_id = auth.uid()
  )
);

drop policy if exists "Authenticated users can create participants" on public.conversation_participants;
create policy "Authenticated users can create participants"
on public.conversation_participants for insert to authenticated
with check (true);

drop policy if exists "Users can read own conversation participants" on public.conversation_participants;
create policy "Users can read own conversation participants"
on public.conversation_participants for select to authenticated
using (
  user_id = auth.uid()
  or exists (
    select 1
    from public.conversation_participants cp
    where cp.conversation_id = conversation_participants.conversation_id
      and cp.user_id = auth.uid()
  )
);

drop policy if exists "Participants can read messages" on public.messages;
create policy "Participants can read messages"
on public.messages for select to authenticated
using (
  exists (
    select 1
    from public.conversation_participants cp
    where cp.conversation_id = messages.conversation_id
      and cp.user_id = auth.uid()
  )
);

drop policy if exists "Participants can send messages" on public.messages;
create policy "Participants can send messages"
on public.messages for insert to authenticated
with check (
  sender_id = auth.uid()
  and exists (
    select 1
    from public.conversation_participants cp
    where cp.conversation_id = messages.conversation_id
      and cp.user_id = auth.uid()
  )
);

drop policy if exists "Participants can mark messages read" on public.messages;
create policy "Participants can mark messages read"
on public.messages for update to authenticated
using (
  exists (
    select 1
    from public.conversation_participants cp
    where cp.conversation_id = messages.conversation_id
      and cp.user_id = auth.uid()
  )
)
with check (
  exists (
    select 1
    from public.conversation_participants cp
    where cp.conversation_id = messages.conversation_id
      and cp.user_id = auth.uid()
  )
);

drop policy if exists "Authenticated users can create notifications" on public.notifications;
create policy "Authenticated users can create notifications"
on public.notifications for insert to authenticated
with check (true);
