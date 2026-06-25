-- Inspect current database state for campus_needs.priority
-- Run this in Supabase SQL Editor to see the exact current definitions

-- ============================================
-- 1. Check the campus_needs.priority column definition
-- ============================================
SELECT 
  column_name,
  data_type,
  udt_name,
  column_default,
  is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'campus_needs'
  AND column_name = 'priority';

-- ============================================
-- 2. Check the campus_needs_priority_check constraint
-- ============================================
SELECT 
  conname AS constraint_name,
  pg_get_constraintdef(c.oid) AS constraint_definition
FROM pg_constraint c
JOIN pg_namespace n ON n.oid = c.connamespace
WHERE conrelid = 'public.campus_needs'::regclass
  AND conname = 'campus_needs_priority_check';

-- ============================================
-- 3. Check the need_priority enum type definition
-- ============================================
SELECT 
  t.typname AS enum_type_name,
  e.enumlabel AS enum_value
FROM pg_type t 
JOIN pg_enum e ON t.oid = e.enumtypid  
WHERE t.typname = 'need_priority'
ORDER BY e.enumsortorder;

-- ============================================
-- 4. Also check all constraints on campus_needs
-- ============================================
SELECT 
  conname AS constraint_name,
  contype AS constraint_type,
  pg_get_constraintdef(c.oid) AS constraint_definition
FROM pg_constraint c
WHERE conrelid = 'public.campus_needs'::regclass;