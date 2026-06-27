-- ============================================================
-- MIGRATION: 20260629_fix_sale_payment_flow.sql
-- Ensures the `purchases` table and its RLS policies are correctly
-- set up so that marketplace Sale payments succeed.
-- Safe to run multiple times (all statements are idempotent).
-- ============================================================

-- ============================================================
-- SECTION 1: Ensure `purchases` table exists
-- ============================================================

CREATE TABLE IF NOT EXISTS public.purchases (
  id         uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
  item_id    uuid        NOT NULL REFERENCES public.items(id) ON DELETE CASCADE,
  buyer_id   uuid        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  seller_id  uuid        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  price      numeric     NOT NULL,
  total_price numeric,
  status     text        NOT NULL DEFAULT 'completed',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_purchases_buyer_id  ON public.purchases(buyer_id);
CREATE INDEX IF NOT EXISTS idx_purchases_seller_id ON public.purchases(seller_id);
CREATE INDEX IF NOT EXISTS idx_purchases_item_id   ON public.purchases(item_id);

ALTER TABLE public.purchases ENABLE ROW LEVEL SECURITY;

-- ============================================================
-- SECTION 2: RLS policies for `purchases`
-- ============================================================

DROP POLICY IF EXISTS "Users can read own purchases"  ON public.purchases;
DROP POLICY IF EXISTS "Buyers can create purchases"   ON public.purchases;

CREATE POLICY "Users can read own purchases"
ON public.purchases FOR SELECT TO authenticated
USING (buyer_id = auth.uid() OR seller_id = auth.uid());

CREATE POLICY "Buyers can create purchases"
ON public.purchases FOR INSERT TO authenticated
WITH CHECK (buyer_id = auth.uid());

-- ============================================================
-- SECTION 3: Ensure campus_need_offers columns exist
-- ============================================================

ALTER TABLE public.campus_need_offers
  ADD COLUMN IF NOT EXISTS status text NOT NULL DEFAULT 'pending';

ALTER TABLE public.campus_need_offers
  ADD COLUMN IF NOT EXISTS updated_at timestamptz NOT NULL DEFAULT now();

DO $$ BEGIN
  CREATE TYPE offer_type AS ENUM ('Sale', 'Rental');
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

ALTER TABLE public.campus_need_offers
  ADD COLUMN IF NOT EXISTS offer_type offer_type NOT NULL DEFAULT 'Sale';

ALTER TABLE public.campus_need_offers
  ADD COLUMN IF NOT EXISTS product_name        text    NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS product_description text             DEFAULT '',
  ADD COLUMN IF NOT EXISTS product_images      text[]           DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS price               numeric;

-- ============================================================
-- END OF MIGRATION
-- ============================================================
