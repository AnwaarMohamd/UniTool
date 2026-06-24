-- ============================================
-- Share Hub Database Enhancements
-- Migration Date: 2026-01-20
-- Purpose: Enable full Share Hub functionality
-- ============================================

-- ============================================
-- SECTION 1: Create ENUM Types
-- ============================================

-- Request type enum (Borrow, Rent, Buy, Need Help)
DO $$ BEGIN
  CREATE TYPE request_type AS ENUM ('Borrow', 'Rent', 'Buy', 'Need Help');
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

-- Budget type enum (Free, Monetary, Barter)
DO $$ BEGIN
  CREATE TYPE budget_type AS ENUM ('Free', 'Monetary', 'Barter');
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

-- Urgency level enum (Normal, Urgent, Very Urgent)
DO $$ BEGIN
  CREATE TYPE urgency_level AS ENUM ('Normal', 'Urgent', 'Very Urgent');
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

-- Offer status enum (pending, accepted, rejected, withdrawn)
DO $$ BEGIN
  CREATE TYPE offer_status AS ENUM ('pending', 'accepted', 'rejected', 'withdrawn');
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

-- ============================================
-- SECTION 2: Enhance campus_needs Table
-- ============================================

-- Add request_type column (CRITICAL)
ALTER TABLE campus_needs 
  ADD COLUMN IF NOT EXISTS request_type request_type NOT NULL DEFAULT 'Need Help';

-- Add budget_type column (RECOMMENDED)
ALTER TABLE campus_needs 
  ADD COLUMN IF NOT EXISTS budget_type budget_type NOT NULL DEFAULT 'Free';

-- Add urgency column (RECOMMENDED)
ALTER TABLE campus_needs 
  ADD COLUMN IF NOT EXISTS urgency urgency_level NOT NULL DEFAULT 'Normal';

-- Add images column for Supabase Storage URLs (RECOMMENDED)
-- Stores array of public URLs from Supabase Storage bucket
ALTER TABLE campus_needs 
  ADD COLUMN IF NOT EXISTS images text[] DEFAULT '{}';

-- Add accepted_offer_id column (RECOMMENDED)
-- Tracks which offer was accepted for this need
-- Nullable to avoid circular dependency during creation
ALTER TABLE campus_needs 
  ADD COLUMN IF NOT EXISTS accepted_offer_id uuid REFERENCES campus_need_offers(id) ON DELETE SET NULL;

-- Add location column (OPTIONAL)
ALTER TABLE campus_needs 
  ADD COLUMN IF NOT EXISTS location text;

-- ============================================
-- SECTION 3: Enhance campus_need_offers Table
-- ============================================

-- Add status column (CRITICAL)
ALTER TABLE campus_need_offers 
  ADD COLUMN IF NOT EXISTS status offer_status NOT NULL DEFAULT 'pending';

-- Add proposed_price column (CRITICAL)
-- For Rent and Buy requests where money is involved
ALTER TABLE campus_need_offers 
  ADD COLUMN IF NOT EXISTS proposed_price numeric;

-- Add proposed_duration column (RECOMMENDED)
-- For Borrow and Rent requests (e.g., "2 days", "1 week")
ALTER TABLE campus_need_offers 
  ADD COLUMN IF NOT EXISTS proposed_duration text;

-- ============================================
-- SECTION 4: Enhance notifications Table
-- ============================================

-- Add need_id column (CRITICAL)
-- Links notification to Share Hub request
-- Nullable to not break existing notifications
ALTER TABLE notifications 
  ADD COLUMN IF NOT EXISTS need_id uuid REFERENCES campus_needs(id) ON DELETE CASCADE;

-- Add offer_id column (RECOMMENDED)
-- Links notification to specific offer
-- Nullable to not break existing notifications
ALTER TABLE notifications 
  ADD COLUMN IF NOT EXISTS offer_id uuid REFERENCES campus_need_offers(id) ON DELETE CASCADE;

-- ============================================
-- SECTION 5: Create Indexes (IF NOT EXISTS)
-- ============================================

-- Index on campus_needs.request_type for filtering
CREATE INDEX IF NOT EXISTS idx_campus_needs_request_type 
  ON campus_needs(request_type);

-- Index on campus_needs.status for filtering
CREATE INDEX IF NOT EXISTS idx_campus_needs_status 
  ON campus_needs(status);

-- Index on campus_needs.urgency for sorting
CREATE INDEX IF NOT EXISTS idx_campus_needs_urgency 
  ON campus_needs(urgency);

-- Index on campus_needs.user_id for JOINs
CREATE INDEX IF NOT EXISTS idx_campus_needs_user_id 
  ON campus_needs(user_id);

-- Index on campus_need_offers.status for filtering
CREATE INDEX IF NOT EXISTS idx_campus_need_offers_status 
  ON campus_need_offers(status);

-- Index on campus_need_offers.need_id for JOINs
CREATE INDEX IF NOT EXISTS idx_campus_need_offers_need_id 
  ON campus_need_offers(need_id);

-- Index on campus_need_offers.user_id for filtering
CREATE INDEX IF NOT EXISTS idx_campus_need_offers_user_id 
  ON campus_need_offers(user_id);

-- Index on notifications.need_id for JOINs
CREATE INDEX IF NOT EXISTS idx_notifications_need_id 
  ON notifications(need_id);

-- Index on notifications.offer_id for JOINs
CREATE INDEX IF NOT EXISTS idx_notifications_offer_id 
  ON notifications(offer_id);

-- Index on notifications.user_id for user-specific queries
CREATE INDEX IF NOT EXISTS idx_notifications_user_id 
  ON notifications(user_id);

-- Index on profiles.university for RLS JOINs
CREATE INDEX IF NOT EXISTS idx_profiles_university 
  ON profiles(university);

-- ============================================
-- SECTION 6: Enable Row Level Security (RLS)
-- ============================================

-- Enable RLS on campus_needs (idempotent)
ALTER TABLE campus_needs ENABLE ROW LEVEL SECURITY;

-- Enable RLS on campus_need_offers (idempotent)
ALTER TABLE campus_need_offers ENABLE ROW LEVEL SECURITY;

-- Enable RLS on campus_need_likes (idempotent)
ALTER TABLE campus_need_likes ENABLE ROW LEVEL SECURITY;

-- ============================================
-- SECTION 7: University Isolation RLS Policies
-- ============================================

-- Policy: Users can view needs from their university only
-- Uses JOIN with profiles table (no denormalized column needed)
DO $$ BEGIN
  CREATE POLICY "University isolation - View needs"
  ON campus_needs
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 
      FROM profiles 
      WHERE profiles.id = campus_needs.user_id
      AND profiles.university = (
        SELECT university 
        FROM profiles 
        WHERE id = auth.uid()
      )
    )
  );
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

-- Policy: Users can create needs for their university only
DO $$ BEGIN
  CREATE POLICY "University isolation - Create needs"
  ON campus_needs
  FOR INSERT
  TO authenticated
  WITH CHECK (
    (SELECT university FROM profiles WHERE id = auth.uid()) = (
      SELECT university FROM profiles WHERE id = user_id
    )
  );
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

-- Policy: Users can update their own needs
DO $$ BEGIN
  CREATE POLICY "Update own needs"
  ON campus_needs
  FOR UPDATE
  TO authenticated
  USING (user_id = auth.uid());
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

-- Policy: Users can delete their own needs
DO $$ BEGIN
  CREATE POLICY "Delete own needs"
  ON campus_needs
  FOR DELETE
  TO authenticated
  USING (user_id = auth.uid());
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

-- ============================================
-- SECTION 8: Offer Management RLS Policies
-- ============================================

-- Policy: Users can view offers on needs from their university
DO $$ BEGIN
  CREATE POLICY "View offers on university needs"
  ON campus_need_offers
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 
      FROM campus_needs
      JOIN profiles ON profiles.id = campus_needs.user_id
      WHERE campus_needs.id = campus_need_offers.need_id
      AND profiles.university = (
        SELECT university 
        FROM profiles 
        WHERE id = auth.uid()
      )
    )
  );
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

-- Policy: Users can create offers on needs from their university
DO $$ BEGIN
  CREATE POLICY "Create offers on university needs"
  ON campus_need_offers
  FOR INSERT
  TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 
      FROM campus_needs
      JOIN profiles ON profiles.id = campus_needs.user_id
      WHERE campus_needs.id = campus_need_offers.need_id
      AND profiles.university = (
        SELECT university 
        FROM profiles 
        WHERE id = auth.uid()
      )
    )
    AND user_id = auth.uid()
  );
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

-- Policy: Users can update their own offers
DO $$ BEGIN
  CREATE POLICY "Update own offers"
  ON campus_need_offers
  FOR UPDATE
  TO authenticated
  USING (user_id = auth.uid());
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

-- Policy: Users can delete their own offers
DO $$ BEGIN
  CREATE POLICY "Delete own offers"
  ON campus_need_offers
  FOR DELETE
  TO authenticated
  USING (user_id = auth.uid());
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

-- ============================================
-- SECTION 9: Likes RLS Policies
-- ============================================

-- Policy: Users can view likes on needs from their university
DO $$ BEGIN
  CREATE POLICY "View likes on university needs"
  ON campus_need_likes
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 
      FROM campus_needs
      JOIN profiles ON profiles.id = campus_needs.user_id
      WHERE campus_needs.id = campus_need_likes.need_id
      AND profiles.university = (
        SELECT university 
        FROM profiles 
        WHERE id = auth.uid()
      )
    )
  );
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

-- Policy: Users can like needs from their university
DO $$ BEGIN
  CREATE POLICY "Like needs from university"
  ON campus_need_likes
  FOR INSERT
  TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 
      FROM campus_needs
      JOIN profiles ON profiles.id = campus_needs.user_id
      WHERE campus_needs.id = campus_need_likes.need_id
      AND profiles.university = (
        SELECT university 
        FROM profiles 
        WHERE id = auth.uid()
      )
    )
    AND user_id = auth.uid()
  );
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

-- ============================================
-- SECTION 10: Data Validation Constraints
-- ============================================

-- Ensure proposed_price is non-negative when present
DO $$ BEGIN
  ALTER TABLE campus_need_offers
    ADD CONSTRAINT positive_proposed_price 
    CHECK (proposed_price IS NULL OR proposed_price >= 0);
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

-- Ensure likes_count is non-negative
DO $$ BEGIN
  ALTER TABLE campus_needs
    ADD CONSTRAINT positive_likes_count 
    CHECK (likes_count >= 0);
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

-- Ensure offers_count is non-negative
DO $$ BEGIN
  ALTER TABLE campus_needs
    ADD CONSTRAINT positive_offers_count 
    CHECK (offers_count >= 0);
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

-- ============================================
-- SECTION 11: Helper Functions
-- ============================================

-- Function to get user's university (used in RLS policies)
CREATE OR REPLACE FUNCTION get_user_university(user_uuid uuid)
RETURNS text
LANGUAGE sql
STABLE
AS $$
  SELECT university 
  FROM profiles 
  WHERE id = user_uuid;
$$;

-- ============================================
-- SECTION 12: Deprecate need_offers Table
-- ============================================

-- Mark need_offers as deprecated (do not drop yet)
DO $$ BEGIN
  COMMENT ON TABLE need_offers IS 
    'DEPRECATED: Use campus_need_offers instead. 
     This table is kept for backward compatibility only. 
     Scheduled for removal in next major version.';
EXCEPTION
  WHEN undefined_object THEN null;
END $$;

-- ============================================
-- END OF MIGRATION
-- ============================================