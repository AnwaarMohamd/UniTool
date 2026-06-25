-- Inspect the campus_needs_status_check constraint
-- Run this in Supabase SQL Editor to see allowed values

-- Check the constraint definition
SELECT 
  conname AS constraint_name,
  pg_get_constraintdef(c.oid) AS constraint_definition
FROM pg_constraint c
JOIN pg_namespace n ON n.oid = c.connamespace
WHERE conrelid = 'public.campus_needs'::regclass
  AND conname = 'campus_needs_status_check';

-- Check all constraints on campus_needs
SELECT 
  conname AS constraint_name,
  contype AS constraint_type,
  pg_get_constraintdef(c.oid) AS constraint_definition
FROM pg_constraint c
WHERE conrelid = 'public.campus_needs'::regclass;

-- Check existing status values in the table
SELECT DISTINCT status, COUNT(*) as count
FROM campus_needs
GROUP BY status
ORDER BY count DESC;