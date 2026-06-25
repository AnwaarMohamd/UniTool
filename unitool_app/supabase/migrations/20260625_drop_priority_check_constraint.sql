-- Drop the old check constraint on campus_needs.priority
-- This constraint was automatically created when the enum was defined with title case values

ALTER TABLE campus_needs 
  DROP CONSTRAINT IF EXISTS campus_needs_priority_check;