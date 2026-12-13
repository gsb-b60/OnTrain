-- =============================================================
-- OnTrain Database Security & Automation Config
-- Run order: 1) Grants → 2) RLS Policies → 3) RPCs → 4) Triggers → 5) Seeds
-- =============================================================

-- =============================================================
-- 1) RESTORE SCHEMA USAGE (prerequisite for all table access)
-- =============================================================
GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;

-- =============================================================
-- 2) TABLE GRANTS (scoped, not blanket — RLS is the real gatekeeper)
-- =============================================================

-- Public browsing (anon) + authenticated
GRANT SELECT ON profiles, pt_profiles, service_packages,
      specialties, pt_specialties, pt_certifications, pt_gallery,
      time_slots, platform_settings TO anon, authenticated;

-- profiles: own insert/update (via RLS policies)
GRANT INSERT, UPDATE ON profiles TO authenticated;

-- pt_profiles / service_packages / specialty tables: PT manages own
GRANT INSERT, UPDATE, DELETE ON pt_profiles, service_packages,
      specialties, pt_specialties, pt_certifications, pt_gallery
      TO authenticated;

-- bookings: both parties read + client insert / both update (via RLS)
GRANT SELECT ON bookings, payments TO anon, authenticated;
GRANT INSERT, UPDATE ON bookings TO authenticated;

-- payments: client inserts; both parties read (journal writes stay server-side)
GRANT INSERT ON payments TO authenticated;

-- earnings & payouts: PT self-service only
GRANT SELECT ON pt_earnings TO authenticated;
GRANT SELECT, INSERT ON payouts TO authenticated;

-- reviews / favorites / notifications / disputes
GRANT SELECT ON reviews TO anon, authenticated;
GRANT INSERT, UPDATE ON reviews TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON favorites TO authenticated;
GRANT SELECT, UPDATE ON notifications TO authenticated;
GRANT SELECT, INSERT ON disputes TO authenticated;

-- conversations / messages (any message-based feature later)
GRANT SELECT, INSERT, UPDATE ON conversations, messages TO authenticated;

-- moderation is admin-only: NOTHING granted to public roles

-- Future tables keep these grants by default
ALTER DEFAULT PRIVILEGES IN SCHEMA public
  GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA public
  GRANT SELECT ON TABLES TO anon;

-- =============================================================
-- 3) RLS POLICIES (row-level filters)
-- =============================================================

-- profiles: public read (non-deleted), own insert, own update
DROP POLICY IF EXISTS "Public profiles read" ON profiles;
CREATE POLICY "Public profiles read"
  ON profiles FOR SELECT
  USING (deleted_at IS NULL);

DROP POLICY IF EXISTS "Users update own profile" ON profiles;
CREATE POLICY "Users update own profile"
  ON profiles FOR UPDATE
  USING (auth.uid() = id);

DROP POLICY IF EXISTS "Users insert own profile" ON profiles;
CREATE POLICY "Users insert own profile"
  ON profiles FOR INSERT
  WITH CHECK (auth.uid() = id);

-- pt_profiles: active public read, PT manage own
DROP POLICY IF EXISTS "Active PT profiles public read" ON pt_profiles;
CREATE POLICY "Active PT profiles public read"
  ON pt_profiles FOR SELECT
  USING (status = 'active');

DROP POLICY IF EXISTS "PT manage own profile" ON pt_profiles;
CREATE POLICY "PT manage own profile"
  ON pt_profiles FOR ALL
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- service_packages: active public read, PT manage own
DROP POLICY IF EXISTS "Active packages public read" ON service_packages;
CREATE POLICY "Active packages public read"
  ON service_packages FOR SELECT
  USING (status = 'active');

DROP POLICY IF EXISTS "PT manage own packages" ON service_packages;
CREATE POLICY "PT manage own packages"
  ON service_packages FOR ALL
  USING (auth.uid() = pt_id)
  WITH CHECK (auth.uid() = pt_id);

-- bookings: client insert own, both parties select own, clients cancel only, PTs full lifecycle
DROP POLICY IF EXISTS "Users insert own bookings" ON bookings;
CREATE POLICY "Users insert own bookings"
  ON bookings FOR INSERT
  WITH CHECK (auth.uid() = client_id);

DROP POLICY IF EXISTS "Clients select own bookings" ON bookings;
CREATE POLICY "Clients select own bookings"
  ON bookings FOR SELECT
  USING (auth.uid() = client_id);

DROP POLICY IF EXISTS "PTs select own bookings" ON bookings;
CREATE POLICY "PTs select own bookings"
  ON bookings FOR SELECT
  USING (auth.uid() = pt_id);

DROP POLICY IF EXISTS "Clients cancel own bookings" ON bookings;
CREATE POLICY "Clients cancel own bookings"
  ON bookings FOR UPDATE
  USING (auth.uid() = client_id)
  WITH CHECK (
    auth.uid() = client_id
    AND status IN ('cancelled_by_client', 'refunded', 'disputed')
  );

DROP POLICY IF EXISTS "PTs update own bookings" ON bookings;
CREATE POLICY "PTs update own bookings"
  ON bookings FOR UPDATE
  USING (auth.uid() = pt_id)
  WITH CHECK (auth.uid() = pt_id);

-- payments: client insert own, booking parties read
DROP POLICY IF EXISTS "Clients insert own payments" ON payments;
CREATE POLICY "Clients insert own payments"
  ON payments FOR INSERT
  WITH CHECK (auth.uid() = client_id);

DROP POLICY IF EXISTS "Booking parties read payments" ON payments;
CREATE POLICY "Booking parties read payments"
  ON payments FOR SELECT
  USING (
    auth.uid() = client_id OR
    auth.uid() IN (SELECT pt_id FROM bookings WHERE id = booking_id)
  );

-- pt_earnings: PT read own
DROP POLICY IF EXISTS "PT read own earnings" ON pt_earnings;
CREATE POLICY "PT read own earnings"
  ON pt_earnings FOR SELECT
  USING (auth.uid() = pt_id);

-- platform_settings: public read is_public
DROP POLICY IF EXISTS "Public settings read" ON platform_settings;
CREATE POLICY "Public settings read"
  ON platform_settings FOR SELECT
  USING (is_public = true);

-- reviews: public read approved, client insert own, PT respond own
DROP POLICY IF EXISTS "Public read approved reviews" ON reviews;
CREATE POLICY "Public read approved reviews"
  ON reviews FOR SELECT
  USING (visibility = 'public' AND moderation_status = 'approved');

DROP POLICY IF EXISTS "Users insert own review" ON reviews;
CREATE POLICY "Users insert own review"
  ON reviews FOR INSERT
  WITH CHECK (auth.uid() = client_id);

DROP POLICY IF EXISTS "PT respond to own reviews" ON reviews;
CREATE POLICY "PT respond to own reviews"
  ON reviews FOR UPDATE
  USING (auth.uid() = pt_id);

-- favorites: users manage own
DROP POLICY IF EXISTS "Users manage own favorites" ON favorites;
CREATE POLICY "Users manage own favorites"
  ON favorites FOR ALL
  USING (auth.uid() = client_id)
  WITH CHECK (auth.uid() = client_id);

-- notifications: users read/update own
DROP POLICY IF EXISTS "Users read own notifications" ON notifications;
CREATE POLICY "Users read own notifications"
  ON notifications FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users update own notifications" ON notifications;
CREATE POLICY "Users update own notifications"
  ON notifications FOR UPDATE USING (auth.uid() = user_id);

-- disputes: parties read/insert own
DROP POLICY IF EXISTS "Parties read own disputes" ON disputes;
CREATE POLICY "Parties read own disputes"
  ON disputes FOR SELECT
  USING (auth.uid() IN (initiated_by, against_user_id));

DROP POLICY IF EXISTS "Parties insert disputes" ON disputes;
CREATE POLICY "Parties insert disputes"
  ON disputes FOR INSERT
  WITH CHECK (auth.uid() = initiated_by);

-- time_slots: read only free slots (booking via RPC)
DROP POLICY IF EXISTS "Read free slots" ON time_slots;
CREATE POLICY "Read free slots"
  ON time_slots FOR SELECT
  USING (is_booked = FALSE);

-- payouts: PT read/insert own
DROP POLICY IF EXISTS "PT read own payouts" ON payouts;
CREATE POLICY "PT read own payouts"
  ON payouts FOR SELECT USING (auth.uid() = pt_id);

DROP POLICY IF EXISTS "PT request payouts" ON payouts;
CREATE POLICY "PT request payouts"
  ON payouts FOR INSERT WITH CHECK (auth.uid() = pt_id);

-- =============================================================
-- 4) SECURITY DEFINER RPC: ATOMIC BOOKING
-- =============================================================
CREATE OR REPLACE FUNCTION create_booking(
  p_slot_id UUID,
  p_price_cents INT,
  p_platform_commission_percent DECIMAL(5,2),
  p_platform_commission_fixed_cents INT,
  p_pt_earnings_cents INT
) RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_slot RECORD;
  v_booking_id UUID;
  v_role user_role;
BEGIN
  SELECT role INTO v_role FROM profiles WHERE id = auth.uid();
  IF NOT FOUND OR v_role <> 'client' THEN
    RAISE EXCEPTION 'Only clients can book sessions';
  END IF;

  SELECT * INTO v_slot
  FROM time_slots
  WHERE id = p_slot_id
    AND is_available = TRUE
    AND is_booked = FALSE
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Slot not available';
  END IF;

  INSERT INTO bookings (
    client_id, pt_id, service_package_id, start_at, end_at, timezone,
    price_cents, currency,
    platform_commission_percent, platform_commission_fixed_cents,
    pt_earnings_cents, status, payment_status
  ) VALUES (
    auth.uid(), v_slot.pt_id, v_slot.service_package_id,
    v_slot.start_at, v_slot.end_at, v_slot.timezone,
    p_price_cents, 'VND',
    p_platform_commission_percent, p_platform_commission_fixed_cents,
    p_pt_earnings_cents, 'pending', 'pending'
  ) RETURNING id INTO v_booking_id;

  UPDATE time_slots
  SET is_booked = TRUE, booking_id = v_booking_id
  WHERE id = p_slot_id;

  RETURN v_booking_id;
END;
$$;

REVOKE ALL ON FUNCTION create_booking FROM PUBLIC;
GRANT EXECUTE ON FUNCTION create_booking TO authenticated;

-- =============================================================
-- 4b) SECURITY DEFINER RPC: ATOMIC PAYOUT REQUEST
-- Mirrored in supabase/migrations/0013_request_payout.sql
-- =============================================================
CREATE OR REPLACE FUNCTION request_payout()
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_pt_id UUID := auth.uid();
  v_total INT;
  v_min INT;
  v_payout_id UUID;
  v_period_start DATE;
  v_earning_ids UUID[];
  v_acct_name TEXT;
  v_acct_no TEXT;
  v_bank TEXT;
  v_branch TEXT;
BEGIN
  IF v_pt_id IS NULL THEN
    RAISE EXCEPTION 'not authenticated';
  END IF;

  -- Serialize payout requests per PT so two taps cannot double-link earnings.
  PERFORM pg_advisory_xact_lock(hashtext(v_pt_id::text));

  SELECT bank_account_name, bank_account_number, bank_name, bank_branch
    INTO v_acct_name, v_acct_no, v_bank, v_branch
    FROM pt_profiles
   WHERE id = v_pt_id;

  IF NOT FOUND
     OR COALESCE(v_acct_name, '') = ''
     OR COALESCE(v_acct_no, '') = ''
     OR COALESCE(v_bank, '') = '' THEN
    RAISE EXCEPTION 'bank details not configured';
  END IF;

  -- Capture the exact earning rows in the same statement that totals them.
  -- A booking can be released concurrently; without capturing ids, the later
  -- UPDATE could link an earning whose amount was not included in v_total.
  SELECT COALESCE(SUM(net_amount_cents), 0),
         MIN(created_at)::DATE,
         COALESCE(array_agg(id), '{}'::UUID[])
    INTO v_total, v_period_start, v_earning_ids
    FROM (
      SELECT id, net_amount_cents, created_at
        FROM pt_earnings
       WHERE pt_id = v_pt_id
         AND is_released = TRUE
         AND payout_id IS NULL
       FOR UPDATE
    ) eligible;

  IF v_total = 0 THEN
    RAISE EXCEPTION 'no available earnings';
  END IF;

  SELECT COALESCE((value ->> 'min_amount')::INT, 50000)
    INTO v_min
    FROM platform_settings
   WHERE key = 'payout_min_amount_cents';

  IF v_total < COALESCE(v_min, 50000) THEN
    RAISE EXCEPTION 'below minimum payout';
  END IF;

  INSERT INTO payouts (
    pt_id, amount_cents, currency, period_start, period_end, status,
    bank_account_name, bank_account_number, bank_name, bank_branch
  ) VALUES (
    v_pt_id, v_total, 'VND', v_period_start, CURRENT_DATE, 'pending',
    v_acct_name, v_acct_no, v_bank, v_branch
  ) RETURNING id INTO v_payout_id;

  UPDATE pt_earnings
     SET payout_id = v_payout_id
   WHERE id = ANY(v_earning_ids);

  RETURN v_payout_id;
END;
$$;

REVOKE ALL ON FUNCTION request_payout FROM PUBLIC;
GRANT EXECUTE ON FUNCTION request_payout TO authenticated;

-- =============================================================
-- 4c) SECURITY DEFINER RPC: ATOMIC CANCELLATION + REFUND
-- Mirrored in supabase/migrations/0016_cancel_booking_with_fee.sql
-- =============================================================
DROP FUNCTION IF EXISTS public.cancel_booking_with_fee(UUID, TEXT, TEXT);

CREATE OR REPLACE FUNCTION public.cancel_booking_with_fee(
  p_booking_id UUID,
  p_cancelled_by TEXT,
  p_reason TEXT DEFAULT NULL
)
RETURNS public.bookings
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_booking public.bookings;
  v_role public.user_role;
  v_policy JSONB;
  v_free_until_hours INT;
  v_late_fee_percent INT;
  v_hours_before INT;
  v_fee_cents INT;
  v_refund_cents INT;
  v_reason_code TEXT;
  v_status public.booking_status;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'not authenticated';
  END IF;

  IF p_cancelled_by NOT IN ('client', 'pt', 'admin') THEN
    RAISE EXCEPTION 'invalid cancelling party';
  END IF;

  SELECT * INTO v_booking
    FROM bookings
   WHERE id = p_booking_id
   FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'booking not found';
  END IF;

  SELECT role INTO v_role
    FROM profiles
   WHERE id = auth.uid();

  IF NOT FOUND THEN
    RAISE EXCEPTION 'not authenticated';
  END IF;

  IF p_cancelled_by = 'client' THEN
    IF v_booking.client_id <> auth.uid() OR v_role <> 'client' THEN
      RAISE EXCEPTION 'not allowed';
    END IF;
  ELSIF p_cancelled_by = 'pt' THEN
    IF v_booking.pt_id <> auth.uid() OR v_role <> 'pt' THEN
      RAISE EXCEPTION 'not allowed';
    END IF;
  ELSIF v_role <> 'admin' THEN
    RAISE EXCEPTION 'not allowed';
  END IF;

  IF v_booking.status NOT IN ('pending', 'confirmed') THEN
    RAISE EXCEPTION 'booking cannot be cancelled from status %', v_booking.status;
  END IF;

  SELECT value INTO v_policy
    FROM platform_settings
   WHERE key = 'cancellation_policy';

  v_free_until_hours := COALESCE(
    (v_policy ->> 'free_until_hours_before')::INT, 24
  );
  v_late_fee_percent := COALESCE(
    (v_policy ->> 'late_fee_percent')::INT, 50
  );

  IF p_cancelled_by = 'admin' THEN
    v_fee_cents := 0;
    v_reason_code := 'admin_cancel';
  ELSE
    v_hours_before := TRUNC(
      EXTRACT(EPOCH FROM (v_booking.start_at - NOW())) / 3600
    )::INT;

    IF v_hours_before >= v_free_until_hours THEN
      v_fee_cents := 0;
      v_reason_code := 'free_cancel';
    ELSE
      v_fee_cents := ROUND(
        v_booking.price_cents * v_late_fee_percent / 100.0
      )::INT;
      v_reason_code := 'late_cancel';
    END IF;
  END IF;

  v_refund_cents := GREATEST(v_booking.price_cents - v_fee_cents, 0);
  v_status := ('cancelled_by_' || p_cancelled_by)::public.booking_status;

  UPDATE bookings
     SET status = v_status,
         cancelled_by = auth.uid(),
         cancelled_at = NOW(),
         cancellation_reason = COALESCE(NULLIF(p_reason, ''), v_reason_code),
         cancellation_fee_cents = v_fee_cents,
         payment_status = CASE
           WHEN v_refund_cents > 0 THEN 'refunded'::public.payment_status
           ELSE 'held'::public.payment_status
         END,
         updated_at = NOW()
   WHERE id = p_booking_id
   RETURNING * INTO v_booking;

  IF v_refund_cents > 0 THEN
    INSERT INTO payments (
      booking_id, client_id, amount_cents, platform_commission_cents,
      pt_amount_cents, payment_method, status, external_payment_id,
      refunded_at
    ) VALUES (
      p_booking_id, v_booking.client_id, v_refund_cents, v_fee_cents,
      0, 'stripe', 'refunded',
      'refund_' || replace(gen_random_uuid()::TEXT, '-', ''),
      NOW()
    );
  END IF;

  RETURN v_booking;
END;
$$;

REVOKE ALL ON FUNCTION public.cancel_booking_with_fee(UUID, TEXT, TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.cancel_booking_with_fee(UUID, TEXT, TEXT) TO authenticated;

-- =============================================================
-- 5) AUTOMATION TRIGGERS
-- =============================================================

-- Release escrow + create earnings when booking completes
CREATE OR REPLACE FUNCTION release_payment_on_completion()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NEW.status = 'completed' AND OLD.status IS DISTINCT FROM 'completed' THEN
    UPDATE payments
    SET status = 'released', released_at = NOW()
    WHERE id = NEW.payment_id AND status = 'held';

    IF NEW.payment_id IS NOT NULL THEN
      INSERT INTO pt_earnings (
        pt_id, booking_id, payment_id,
        gross_amount_cents, platform_commission_percent,
        platform_commission_fixed_cents, platform_commission_cents,
        net_amount_cents, is_released, released_at
      )
      SELECT NEW.pt_id, NEW.id, NEW.payment_id,
             NEW.price_cents, NEW.platform_commission_percent,
             NEW.platform_commission_fixed_cents,
             p.platform_commission_cents,
             NEW.pt_earnings_cents, TRUE, NOW()
      FROM payments p WHERE p.id = NEW.payment_id;
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_release_payment_and_earnings ON bookings;
CREATE TRIGGER trg_release_payment_and_earnings
AFTER UPDATE ON bookings
FOR EACH ROW
WHEN (NEW.status = 'completed')
EXECUTE FUNCTION release_payment_on_completion();

-- Release linked earnings when a payout fails or is cancelled
-- Mirrored in supabase/migrations/0014_release_earnings_on_payout_failure.sql
CREATE OR REPLACE FUNCTION release_earnings_on_payout_failure()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NEW.status IN ('failed', 'cancelled')
     AND OLD.status IS DISTINCT FROM NEW.status THEN
    UPDATE pt_earnings
       SET payout_id = NULL
     WHERE payout_id = NEW.id;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_release_earnings_on_payout_failure ON payouts;
CREATE TRIGGER trg_release_earnings_on_payout_failure
AFTER UPDATE OF status ON payouts
FOR EACH ROW
EXECUTE FUNCTION release_earnings_on_payout_failure();

-- Update PT rating on review (already exists in live schema - keep as reference)
-- DROP TRIGGER IF EXISTS trg_update_pt_rating ON reviews;
-- CREATE TRIGGER trg_update_pt_rating ... (see live-schema.md)

-- =============================================================
-- 6) SEED MISSING SETTINGS
-- =============================================================
INSERT INTO platform_settings (key, value, description, is_public)
VALUES ('payout_min_amount_cents',
        '{"min_amount": 50000}',
        'Minimum payout threshold for PTs', true)
ON CONFLICT (key) DO NOTHING;