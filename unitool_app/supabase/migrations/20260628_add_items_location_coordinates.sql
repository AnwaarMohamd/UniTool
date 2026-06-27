-- Add location coordinates to items table for Add Item map support
ALTER TABLE public.items
  ADD COLUMN IF NOT EXISTS latitude double precision,
  ADD COLUMN IF NOT EXISTS longitude double precision;
