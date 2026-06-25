-- ============================================
-- Share Hub Workflow Migration
-- Purpose: Transform Share Hub to Need→Offer→Payment workflow
-- ============================================

-- ============================================
-- SECTION 1: Update campus_needs Table
-- ============================================

-- Add new priority enum
DO $$ BEGIN
  CREATE TYPE need_priority AS ENUM ('low', 'medium', 'urgent');
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

-- Add priority field (KEEP category for filtering)
ALTER TABLE campus_needs 
  ADD COLUMN IF NOT EXISTS priority need_priority NOT NULL DEFAULT 'medium';

-- ============================================
-- SECTION 2: Update campus_need_offers Table
-- ============================================

-- Add offer type enum
DO $$ BEGIN
  CREATE TYPE offer_type AS ENUM ('Sale', 'Rental');
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

-- Add new fields to campus_need_offers
ALTER TABLE campus_need_offers 
  ADD COLUMN IF NOT EXISTS product_name text NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS product_description text DEFAULT '',
  ADD COLUMN IF NOT EXISTS product_images text[] DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS offer_type offer_type NOT NULL DEFAULT 'Sale',
  ADD COLUMN IF NOT EXISTS price numeric;

-- Create indexes
CREATE INDEX IF NOT EXISTS idx_campus_need_offers_offer_type 
  ON campus_need_offers(offer_type);

-- ============================================
-- SECTION 3: Create saved_needs Table
-- ============================================

CREATE TABLE IF NOT EXISTS saved_needs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  need_id uuid NOT NULL REFERENCES campus_needs(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(user_id, need_id)
);

CREATE INDEX IF NOT EXISTS idx_saved_needs_user_id 
  ON saved_needs(user_id);

CREATE INDEX IF NOT EXISTS idx_saved_needs_need_id 
  ON saved_needs(need_id);

-- ============================================
-- SECTION 4: Create need_reports Table
-- ============================================

CREATE TABLE IF NOT EXISTS need_reports (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  need_id uuid NOT NULL REFERENCES campus_needs(id) ON DELETE CASCADE,
  reporter_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  reason text NOT NULL,
  status text NOT NULL DEFAULT 'pending',
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(need_id, reporter_id)
);

CREATE INDEX IF NOT EXISTS idx_need_reports_need_id 
  ON need_reports(need_id);

-- ============================================
-- SECTION 5: Create offer_reports Table
-- ============================================

CREATE TABLE IF NOT EXISTS offer_reports (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  offer_id uuid NOT NULL REFERENCES campus_need_offers(id) ON DELETE CASCADE,
  reporter_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  reason text NOT NULL,
  status text NOT NULL DEFAULT 'pending',
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(offer_id, reporter_id)
);

CREATE INDEX IF NOT EXISTS idx_offer_reports_offer_id 
  ON offer_reports(offer_id);

-- ============================================
-- SECTION 6: Enable RLS on new tables
-- ============================================

ALTER TABLE saved_needs ENABLE ROW LEVEL SECURITY;
ALTER TABLE need_reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE offer_reports ENABLE ROW LEVEL SECURITY;

-- ============================================
-- SECTION 7: RLS Policies for saved_needs
-- ============================================

DO $$ BEGIN
  CREATE POLICY "Users can view their saved needs"
  ON saved_needs
  FOR SELECT
  TO authenticated
  USING (user_id = auth.uid());
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
  CREATE POLICY "Users can save needs"
  ON saved_needs
  FOR INSERT
  TO authenticated
  WITH CHECK (user_id = auth.uid());
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
  CREATE POLICY "Users can unsave needs"
  ON saved_needs
  FOR DELETE
  TO authenticated
  USING (user_id = auth.uid());
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

-- ============================================
-- SECTION 8: RLS Policies for reports
-- ============================================

DO $$ BEGIN
  CREATE POLICY "Users can view their own need reports"
  ON need_reports
  FOR SELECT
  TO authenticated
  USING (reporter_id = auth.uid());
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
  CREATE POLICY "Users can create need reports"
  ON need_reports
  FOR INSERT
  TO authenticated
  WITH CHECK (reporter_id = auth.uid());
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
  CREATE POLICY "Users can view their own offer reports"
  ON offer_reports
  FOR SELECT
  TO authenticated
  USING (reporter_id = auth.uid());
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
  CREATE POLICY "Users can create offer reports"
  ON offer_reports
  FOR INSERT
  TO authenticated
  WITH CHECK (reporter_id = auth.uid());
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

-- ============================================
-- SECTION 9: Add validation constraints
-- ============================================

DO $$ BEGIN
  ALTER TABLE campus_need_offers
    ADD CONSTRAINT positive_offer_price 
    CHECK (price IS NULL OR price >= 0);
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

-- ============================================
-- END OF MIGRATION
-- ============================================