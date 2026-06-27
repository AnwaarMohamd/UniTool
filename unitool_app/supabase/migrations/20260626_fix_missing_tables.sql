-- Fix missing tables and functions for production
-- This migration ensures all required tables and functions exist

-- ============================================
-- SECTION 1: Create purchases table if missing
-- ============================================

CREATE TABLE IF NOT EXISTS purchases (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  item_id uuid NOT NULL,
  buyer_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  seller_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  price numeric NOT NULL,
  total_price numeric NOT NULL,
  status text NOT NULL DEFAULT 'completed',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_purchases_buyer_id 
  ON purchases(buyer_id);

CREATE INDEX IF NOT EXISTS idx_purchases_seller_id 
  ON purchases(seller_id);

CREATE INDEX IF NOT EXISTS idx_purchases_item_id 
  ON purchases(item_id);

-- ============================================
-- SECTION 2: Ensure conversations has required columns
-- ============================================

DO $$ 
BEGIN
  -- Add item_id if missing
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'conversations' AND column_name = 'item_id'
  ) THEN
    ALTER TABLE conversations ADD COLUMN item_id uuid;
  END IF;

  -- Add rental_id if missing
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'conversations' AND column_name = 'rental_id'
  ) THEN
    ALTER TABLE conversations ADD COLUMN rental_id uuid;
  END IF;

  -- Add purchase_id if missing
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'conversations' AND column_name = 'purchase_id'
  ) THEN
    ALTER TABLE conversations ADD COLUMN purchase_id uuid;
  END IF;
END $$;

-- ============================================
-- SECTION 3: Create return_rental function
-- ============================================

CREATE OR REPLACE FUNCTION return_rental(
  p_rental_id uuid,
  p_user_id uuid
)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  rental_record record;
  item_id_var uuid;
BEGIN
  -- Get rental details
  SELECT * INTO rental_record
  FROM rentals
  WHERE id = p_rental_id AND (renter_id = p_user_id OR owner_id = p_user_id);
  
  IF NOT FOUND THEN
    RETURN json_build_object('success', false, 'error', 'Rental not found');
  END IF;
  
  -- Update rental status
  UPDATE rentals
  SET status = 'returned', updated_at = now()
  WHERE id = p_rental_id;
  
  -- Get item_id and update availability
  item_id_var := rental_record.item_id;
  
  UPDATE items
  SET available = true, updated_at = now()
  WHERE id = item_id_var;
  
  RETURN json_build_object(
    'success', true,
    'rental_id', p_rental_id,
    'item_id', item_id_var
  );
END;
$$;

-- ============================================
-- SECTION 4: Enable RLS on purchases
-- ============================================

ALTER TABLE purchases ENABLE ROW LEVEL SECURITY;

-- Buyers can view their purchases
CREATE POLICY "Buyers can view their purchases"
ON purchases FOR SELECT TO authenticated
USING (buyer_id = auth.uid());

-- Sellers can view sales of their items
CREATE POLICY "Sellers can view their sales"
ON purchases FOR SELECT TO authenticated
USING (seller_id = auth.uid());

-- ============================================
-- SECTION 5: Create increment/decrement functions for likes
-- ============================================

CREATE OR REPLACE FUNCTION increment_need_likes(need_id uuid)
RETURNS void
LANGUAGE sql
AS $$
  UPDATE campus_needs 
  SET likes_count = COALESCE(likes_count, 0) + 1 
  WHERE id = need_id;
$$;

CREATE OR REPLACE FUNCTION decrement_need_likes(need_id uuid)
RETURNS void
LANGUAGE sql
AS $$
  UPDATE campus_needs 
  SET likes_count = GREATEST(COALESCE(likes_count, 0) - 1, 0) 
  WHERE id = need_id;
$$;

-- ============================================
-- SECTION 6: Create campus_need_likes table
-- ============================================

CREATE TABLE IF NOT EXISTS campus_need_likes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  need_id uuid NOT NULL REFERENCES campus_needs(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(need_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_campus_need_likes_need_id 
  ON campus_need_likes(need_id);

CREATE INDEX IF NOT EXISTS idx_campus_need_likes_user_id 
  ON campus_need_likes(user_id);

ALTER TABLE campus_need_likes ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view need likes"
ON campus_need_likes FOR SELECT TO authenticated
USING (true);

CREATE POLICY "Users can like needs"
ON campus_need_likes FOR INSERT TO authenticated
WITH CHECK (user_id = auth.uid());

CREATE POLICY "Users can unlike needs"
ON campus_need_likes FOR DELETE TO authenticated
USING (user_id = auth.uid());

-- ============================================
-- END OF MIGRATION
-- ============================================