-- ============================================================
-- MIGRATION: 20260628_marketplace_checkout_fixes.sql
-- Final fixes for marketplace checkout/return flow.
-- Does NOT create 'purchases' — production may use
-- 'transactions', 'purchases', or 'orders'. The Flutter code
-- tries all three at runtime.
-- ============================================================

-- ============================================================
-- SECTION 1: Ensure return_rental(p_rental_id, p_user_id) exists.
-- The Flutter code calls this RPC and falls back to manual
-- DB updates if the function is missing.
-- ============================================================

DROP FUNCTION IF EXISTS public.return_rental(uuid);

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
  SELECT item_id, borrower_id, renter_id
  INTO   v_item_id, v_borrower, v_renter
  FROM   public.rentals
  WHERE  id = p_rental_id;

  IF v_item_id IS NULL THEN
    RETURN json_build_object('success', false, 'error', 'Rental not found');
  END IF;

  IF v_borrower IS DISTINCT FROM p_user_id
     AND v_renter IS DISTINCT FROM p_user_id THEN
    RETURN json_build_object('success', false, 'error', 'Not authorised to return this rental');
  END IF;

  UPDATE public.rentals
  SET    status     = 'returned',
         updated_at = now()
  WHERE  id = p_rental_id;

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
-- SECTION 2: Ensure release_expired_rental_items() exists
-- ============================================================

CREATE OR REPLACE FUNCTION public.release_expired_rental_items()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  UPDATE public.rentals
  SET    status     = 'completed',
         updated_at = now()
  WHERE  status IN ('active', 'confirmed', 'paid')
    AND  end_date < current_date;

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
-- END OF MIGRATION
-- ============================================================