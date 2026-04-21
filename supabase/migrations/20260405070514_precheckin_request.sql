-- ============================================================
-- Migration: precheckin_request table
-- Module: Pre-Checkin Flow
-- ============================================================

-- Step 1: Create ENUM type for precheckin status
DROP TYPE IF EXISTS public.precheckin_status CASCADE;
CREATE TYPE public.precheckin_status AS ENUM (
  'requested',
  'accepted',
  'checked_in'
);

-- Step 2: Create precheckin_request table
CREATE TABLE IF NOT EXISTS public.precheckin_request (
  request_id    UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id       UUID NOT NULL REFERENCES public.users(user_id) ON DELETE CASCADE,
  property_id   UUID NOT NULL REFERENCES public.hotel_property(property_id) ON DELETE CASCADE,
  stay_id       UUID NOT NULL REFERENCES public.stay(stay_id) ON DELETE CASCADE,
  room_id       UUID REFERENCES public.rooms(room_id) ON DELETE SET NULL,
  status        public.precheckin_status NOT NULL DEFAULT 'requested'::public.precheckin_status,
  req_createdat TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT now(),
  req_updatedat TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT now()
);

-- Step 3: Indexes for fast lookups
CREATE INDEX IF NOT EXISTS idx_precheckin_user_id
  ON public.precheckin_request(user_id);

CREATE INDEX IF NOT EXISTS idx_precheckin_stay_id
  ON public.precheckin_request(stay_id);

CREATE INDEX IF NOT EXISTS idx_precheckin_property_id
  ON public.precheckin_request(property_id);

-- Step 4: Unique constraint — only ONE active precheckin per stay
-- (prevents duplicate requests for the same stay)
CREATE UNIQUE INDEX IF NOT EXISTS idx_precheckin_unique_stay
  ON public.precheckin_request(stay_id)
  WHERE status IN ('requested', 'accepted');

-- Step 5: Trigger function to auto-update req_updatedat on row change
CREATE OR REPLACE FUNCTION public.set_precheckin_updatedat()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.req_updatedat := now();
  RETURN NEW;
END;
$$;

-- Step 6: Attach trigger
DROP TRIGGER IF EXISTS trg_precheckin_updatedat ON public.precheckin_request;
CREATE TRIGGER trg_precheckin_updatedat
  BEFORE UPDATE ON public.precheckin_request
  FOR EACH ROW
  EXECUTE FUNCTION public.set_precheckin_updatedat();

-- Step 7: Enable RLS
ALTER TABLE public.precheckin_request ENABLE ROW LEVEL SECURITY;

-- Step 8: RLS Policies — open access (matching existing tables in this project)
DROP POLICY IF EXISTS "precheckin_open_access" ON public.precheckin_request;
CREATE POLICY "precheckin_open_access"
  ON public.precheckin_request
  FOR ALL
  TO public
  USING (true)
  WITH CHECK (true);
