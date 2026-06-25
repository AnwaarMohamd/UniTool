-- Fix infinite recursion in conversation_participants RLS policy
-- This migration drops and recreates all policies to ensure no recursion

-- First, drop ALL existing policies on conversation_participants
drop policy if exists "Users can read own conversation participants" on public.conversation_participants;
drop policy if exists "Authenticated users can create participants" on public.conversation_participants;

-- Recreate policies without recursion
create policy "Users can read own conversation participants"
on public.conversation_participants for select to authenticated
using (
  user_id = auth.uid()
);

create policy "Authenticated users can create participants"
on public.conversation_participants for insert to authenticated
with check (true);

-- Also ensure conversations policies are correct
drop policy if exists "Participants can read conversations" on public.conversations;
drop policy if exists "Participants can update conversations" on public.conversations;

create policy "Participants can read conversations"
on public.conversations for select to authenticated
using (
  exists (
    select 1 from public.conversation_participants cp
    where cp.conversation_id = conversations.id
      and cp.user_id = auth.uid()
  )
);

create policy "Participants can update conversations"
on public.conversations for update to authenticated
using (
  exists (
    select 1 from public.conversation_participants cp
    where cp.conversation_id = conversations.id
      and cp.user_id = auth.uid()
  )
)
with check (
  exists (
    select 1 from public.conversation_participants cp
    where cp.conversation_id = conversations.id
      and cp.user_id = auth.uid()
  )
);

-- Ensure messages policies are correct
drop policy if exists "Participants can read messages" on public.messages;
drop policy if exists "Participants can send messages" on public.messages;
drop policy if exists "Participants can mark messages read" on public.messages;

create policy "Participants can read messages"
on public.messages for select to authenticated
using (
  exists (
    select 1 from public.conversation_participants cp
    where cp.conversation_id = messages.conversation_id
      and cp.user_id = auth.uid()
  )
);

create policy "Participants can send messages"
on public.messages for insert to authenticated
with check (
  sender_id = auth.uid()
  and exists (
    select 1 from public.conversation_participants cp
    where cp.conversation_id = messages.conversation_id
      and cp.user_id = auth.uid()
  )
);

create policy "Participants can mark messages read"
on public.messages for update to authenticated
using (
  exists (
    select 1 from public.conversation_participants cp
    where cp.conversation_id = messages.conversation_id
      and cp.user_id = auth.uid()
  )
)
with check (
  exists (
    select 1 from public.conversation_participants cp
    where cp.conversation_id = messages.conversation_id
      and cp.user_id = auth.uid()
  )
);