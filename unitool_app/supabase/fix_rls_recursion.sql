-- Immediate fix for infinite recursion in conversation_participants
-- Run this in Supabase SQL Editor NOW

-- Drop the problematic policy that causes infinite recursion
drop policy if exists "Users can read own conversation participants" on public.conversation_participants;

-- Create a simple, non-recursive policy
create policy "Users can read own conversation participants"
on public.conversation_participants for select to authenticated
using (
  user_id = auth.uid()
);