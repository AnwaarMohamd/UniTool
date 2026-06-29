-- ============================================================
-- MIGRATION: 20260629_fix_share_hub_offer_accept_reject.sql
-- Makes ShareHub offer accept/reject updates work for the need owner.
-- Safe to run more than once.
-- ============================================================

ALTER TABLE IF EXISTS public.need_offers ENABLE ROW LEVEL SECURITY;

ALTER TABLE IF EXISTS public.need_offers
  ADD COLUMN IF NOT EXISTS status text NOT NULL DEFAULT 'pending';

ALTER TABLE IF EXISTS public.need_offers
  ADD COLUMN IF NOT EXISTS payment_status text NOT NULL DEFAULT 'pending';

ALTER TABLE IF EXISTS public.need_offers
  ADD COLUMN IF NOT EXISTS updated_at timestamptz NOT NULL DEFAULT now();

DROP POLICY IF EXISTS "Need owners can update offers on their needs"
ON public.need_offers;

CREATE POLICY "Need owners can update offers on their needs"
ON public.need_offers
FOR UPDATE
TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM public.campus_needs n
    WHERE n.id = need_offers.need_id
      AND n.user_id = auth.uid()
  )
)
WITH CHECK (
  EXISTS (
    SELECT 1
    FROM public.campus_needs n
    WHERE n.id = need_offers.need_id
      AND n.user_id = auth.uid()
  )
);

CREATE OR REPLACE FUNCTION public.accept_need_offer(
  p_need_id uuid,
  p_offer_id uuid
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_need_owner uuid;
  v_offer_status text;
BEGIN
  SELECT user_id
  INTO v_need_owner
  FROM public.campus_needs
  WHERE id = p_need_id;

  IF v_need_owner IS NULL THEN
    RAISE EXCEPTION 'Need not found';
  END IF;

  IF v_need_owner <> auth.uid() THEN
    RAISE EXCEPTION 'Not authorised to accept offers for this need';
  END IF;

  SELECT status
  INTO v_offer_status
  FROM public.need_offers
  WHERE id = p_offer_id
    AND need_id = p_need_id;

  IF v_offer_status IS NULL THEN
    RAISE EXCEPTION 'Offer not found';
  END IF;

  IF v_offer_status <> 'pending' THEN
    RAISE EXCEPTION 'This offer is no longer pending';
  END IF;

  UPDATE public.campus_needs
  SET status = 'completed',
      updated_at = now()
  WHERE id = p_need_id
    AND status IN ('active', 'open');

  IF NOT FOUND THEN
    RAISE EXCEPTION 'This need has already been completed';
  END IF;

  UPDATE public.need_offers
  SET status = 'accepted',
      payment_status = COALESCE(payment_status, 'paid'),
      updated_at = now()
  WHERE id = p_offer_id
    AND need_id = p_need_id;

  UPDATE public.need_offers
  SET status = 'rejected',
      updated_at = now()
  WHERE need_id = p_need_id
    AND id <> p_offer_id
    AND status = 'pending';
END;
$$;

CREATE OR REPLACE FUNCTION public.reject_need_offer(p_offer_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_need_owner uuid;
BEGIN
  SELECT n.user_id
  INTO v_need_owner
  FROM public.need_offers o
  JOIN public.campus_needs n ON n.id = o.need_id
  WHERE o.id = p_offer_id;

  IF v_need_owner IS NULL THEN
    RAISE EXCEPTION 'Offer not found';
  END IF;

  IF v_need_owner <> auth.uid() THEN
    RAISE EXCEPTION 'Not authorised to reject offers for this need';
  END IF;

  UPDATE public.need_offers
  SET status = 'rejected',
      updated_at = now()
  WHERE id = p_offer_id
    AND status = 'pending';
END;
$$;

GRANT EXECUTE ON FUNCTION public.accept_need_offer(uuid, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.reject_need_offer(uuid) TO authenticated;

-- ============================================================
-- END OF MIGRATION
-- ============================================================
