-- ============================================================
-- MIGRATION: 20260627_marketplace_fixes.sql
-- Fix all marketplace purchase/rental/return issues
-- ============================================================

-- ============================================================
-- SECTION 1: Ensure purchases table exists with correct schema
-- ============================================================

CREATE TABLE IF NOT EXISTS public.purchases (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  item_id uuid NOT NULL REFERENCES public.items(id) ON DELETE CASCADE,
  buyer_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  seller_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  price numeric NOT NULL,
  total_price numeric,
  status text NOT NULL DEFAULT 'completed',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_purchases_buyer_id   ON public.purchases(buyer_id);
CREATE INDEX IF NOT EXISTS idx_purchases_seller_id  ON public.purchases(seller_id);
CREATE INDEX IF NOT EXISTS idx_purchases_item_id    ON public.purchases(item_id);

ALTER TABLE public.purchases ENABLE ROW LEVEL SECURITY;

-- Drop old conflicting policies first
DROP POLICY IF EXISTS "Buyers can view their purchases"   ON public.purchases;
DROP POLICY IF EXISTS "Sellers can view their sales"      ON public.purchases;
DROP POLICY IF EXISTS "Users can read own purchases"      ON public.purchases;
DROP POLICY IF EXISTS "Buyers can create purchases"       ON public.purchases;

-- Unified read policy (buyer OR seller can read)
CREATE POLICY "Users can read own purchases"
ON public.purchases FOR SELECT TO authenticated
USING (buyer_id = auth.uid() OR seller_id = auth.uid());

-- Buyers can insert their own purchases
CREATE POLICY "Buyers can create purchases"
ON public.purchases FOR INSERT TO authenticated
WITH CHECK (buyer_id = auth.uid());

-- ============================================================
-- SECTION 2: Ensure rentals table has all required columns
-- ============================================================

-- The rentals table may use borrower_id/lender_id OR renter_id/owner_id.
-- Add aliases so both naming conventions work.
DO $$
BEGIN
  -- Add renter_id as alias for borrower_id if missing
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'rentals' AND column_name = 'renter_id'
  ) THEN
    ALTER TABLE public.rentals ADD COLUMN renter_id uuid REFERENCES public.profiles(id) ON DELETE SET NULL;
  END IF;

  -- Add owner_id as alias for lender_id if missing
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'rentals' AND column_name = 'owner_id'
  ) THEN
    ALTER TABLE public.rentals ADD COLUMN owner_id uuid REFERENCES public.profiles(id) ON DELETE SET NULL;
  END IF;

  -- Add borrower_id if missing
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'rentals' AND column_name = 'borrower_id'
  ) THEN
    ALTER TABLE public.rentals ADD COLUMN borrower_id uuid REFERENCES public.profiles(id) ON DELETE SET NULL;
  END IF;

  -- Add lender_id if missing
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'rentals' AND column_name = 'lender_id'
  ) THEN
    ALTER TABLE public.rentals ADD COLUMN lender_id uuid REFERENCES public.profiles(id) ON DELETE SET NULL;
  END IF;

  -- Add total_price if missing
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'rentals' AND column_name = 'total_price'
  ) THEN
    ALTER TABLE public.rentals ADD COLUMN total_price numeric;
  END IF;

  -- Add updated_at if missing
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'rentals' AND column_name = 'updated_at'
  ) THEN
    ALTER TABLE public.rentals ADD COLUMN updated_at timestamptz DEFAULT now();
  END IF;
END $$;

-- ============================================================
-- SECTION 3: Fix return_rental function
-- The old function (20260614) takes only (uuid) but Flutter
-- calls it with (p_rental_id uuid, p_user_id uuid).
-- We replace it with a version that accepts both signatures.
-- ============================================================

-- Drop old single-argument version if it exists
DROP FUNCTION IF EXISTS public.return_rental(uuid);

-- Create the two-argument version that Flutter calls
CREATE OR REPLACE FUNCTION public.return_rental(
  p_rental_id uuid,
  p_user_id   uuid
)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_item_id    uuid;
  v_borrower   uuid;
  v_renter     uuid;
BEGIN
  -- Fetch rental details
  SELECT item_id, borrower_id, renter_id
  INTO   v_item_id, v_borrower, v_renter
  FROM   public.rentals
  WHERE  id = p_rental_id;

  IF v_item_id IS NULL THEN
    RETURN json_build_object('success', false, 'error', 'Rental not found');
  END IF;

  -- Authorisation: caller must be the borrower or renter
  IF v_borrower IS DISTINCT FROM p_user_id
     AND v_renter IS DISTINCT FROM p_user_id THEN
    RETURN json_build_object('success', false, 'error', 'Not authorised to return this rental');
  END IF;

  -- Mark rental as returned
  UPDATE public.rentals
  SET    status     = 'returned',
         updated_at = now()
  WHERE  id = p_rental_id;

  -- Make item available again
  UPDATE public.items
  SET    available   = true,
         updated_at  = now()
  WHERE  id = v_item_id;

  RETURN json_build_object(
    'success',   true,
    'rental_id', p_rental_id,
    'item_id',   v_item_id
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.return_rental(uuid, uuid) TO authenticated;

-- ============================================================
-- SECTION 4: Ensure release_expired_rental_items exists
-- (idempotent re-create in case it was never applied)
-- ============================================================

CREATE OR REPLACE FUNCTION public.release_expired_rental_items()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- Mark expired active rentals as completed
  UPDATE public.rentals
  SET    status     = 'completed',
         updated_at = now()
  WHERE  status IN ('active', 'confirmed', 'paid')
    AND  end_date < current_date;

  -- Re-enable availability for rent items with no active rental
  UPDATE public.items i
  SET    available = true
  WHERE  i.listing_type = 'rent'
    AND  NOT EXISTS (
           SELECT 1
           FROM   public.rentals r
           WHERE  r.item_id = i.id
             AND  r.status IN ('active', 'confirmed', 'paid')
             AND  r.end_date >= current_date
         );
END;
$$;

GRANT EXECUTE ON FUNCTION public.release_expired_rental_items() TO authenticated;

-- ============================================================
-- SECTION 5: Trigger – mark item unavailable on new rental
-- (idempotent re-create)
-- ============================================================

CREATE OR REPLACE FUNCTION public.set_item_unavailable_on_rental()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NEW.status IN ('active', 'confirmed', 'paid') THEN
    UPDATE public.items
    SET    available = false
    WHERE  id = NEW.item_id;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tr_rental_item_unavailable ON public.rentals;
CREATE TRIGGER tr_rental_item_unavailable
AFTER INSERT ON public.rentals
FOR EACH ROW
EXECUTE FUNCTION public.set_item_unavailable_on_rental();

-- ============================================================
-- SECTION 6: Ensure conversations has required columns
-- ============================================================

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'conversations' AND column_name = 'item_id'
  ) THEN
    ALTER TABLE public.conversations ADD COLUMN item_id uuid REFERENCES public.items(id) ON DELETE SET NULL;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'conversations' AND column_name = 'rental_id'
  ) THEN
    ALTER TABLE public.conversations ADD COLUMN rental_id uuid REFERENCES public.rentals(id) ON DELETE SET NULL;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'conversations' AND column_name = 'purchase_id'
  ) THEN
    ALTER TABLE public.conversations ADD COLUMN purchase_id uuid REFERENCES public.purchases(id) ON DELETE SET NULL;
  END IF;
END $$;

-- ============================================================
-- END OF MIGRATION
-- ============================================================
