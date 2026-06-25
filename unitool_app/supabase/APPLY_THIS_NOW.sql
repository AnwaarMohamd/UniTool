-- COMPLETE FIX FOR BOTH ERRORS
-- Run this entire script in Supabase SQL Editor

-- ============================================
-- PART 1: Fix the priority enum constraint error
-- ============================================

-- Drop the old check constraint
ALTER TABLE campus_needs 
  DROP CONSTRAINT IF EXISTS campus_needs_priority_check;

-- Convert existing data to lowercase
UPDATE campus_needs 
SET priority = 'low' 
WHERE priority::text = 'Low';

UPDATE campus_needs 
SET priority = 'medium' 
WHERE priority::text = 'Medium';

UPDATE campus_needs 
SET priority = 'urgent' 
WHERE priority::text = 'Urgent';

-- Drop the old enum type
DROP TYPE IF EXISTS need_priority;

-- Create new enum with lowercase values
CREATE TYPE need_priority AS ENUM ('low', 'medium', 'urgent');

-- Alter the column to use the new enum
ALTER TABLE campus_needs 
  ALTER COLUMN priority TYPE need_priority 
  USING priority::text::need_priority;

-- Set default to lowercase
ALTER TABLE campus_needs 
  ALTER COLUMN priority SET DEFAULT 'medium';

-- ============================================
-- PART 2: Fix the RLS recursion error
-- ============================================

-- Drop the problematic policy
DROP POLICY IF EXISTS "Users can read own conversation participants" ON public.conversation_participants;

-- Create a simple, non-recursive policy
CREATE POLICY "Users can read own conversation participants"
ON public.conversation_participants FOR SELECT TO authenticated
USING (
  user_id = auth.uid()
);

-- ============================================
-- DONE! Both errors should be fixed now
-- ============================================