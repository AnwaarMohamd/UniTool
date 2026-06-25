-- Fix the need_priority enum to use lowercase values
-- This migration converts the existing enum type to match Flutter's toJson serialization

-- Step 1: Create a new enum type with lowercase values
DO $$ BEGIN
  CREATE TYPE need_priority_new AS ENUM ('low', 'medium', 'urgent');
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

-- Step 2: Alter the campus_needs table to use the new enum type
ALTER TABLE campus_needs 
  ALTER COLUMN priority TYPE need_priority_new 
  USING (
    CASE priority::text
      WHEN 'Low' THEN 'low'::need_priority_new
      WHEN 'Medium' THEN 'medium'::need_priority_new
      WHEN 'Urgent' THEN 'urgent'::need_priority_new
      ELSE 'medium'::need_priority_new
    END
  );

-- Step 3: Drop the old enum type
DROP TYPE IF EXISTS need_priority;

-- Step 4: Rename the new enum type to the original name
ALTER TYPE need_priority_new RENAME TO need_priority;

-- Step 5: Update the default value
ALTER TABLE campus_needs 
  ALTER COLUMN priority SET DEFAULT 'medium';