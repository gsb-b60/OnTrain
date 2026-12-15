-- OnTrain grants, RLS policies and the atomic booking RPC.
--
-- Kept separate from the baseline DDL so schema creation and access control
-- have an explicit migration boundary. This is safe to apply after 0001.

BEGIN;

GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;

GRANT SELECT ON profiles, pt_profiles, service_packages,
  specialties, pt_specialties, pt_certifications, pt_gallery,
  time_slots, platform_settings TO anon, authenticated;
GRANT INSERT, UPDATE ON profiles TO authenticated;
GRANT INSERT, UPDATE, DELETE ON pt_profiles, service_packages,
  specialties, pt_specialties, pt_certifications, pt_gallery TO authenticated;
GRANT SELECT, INSERT, UPDATE ON bookings TO authenticated;
GRANT SELECT, INSERT ON payments TO authenticated;
GRANT SELECT ON pt_earnings TO authenticated;
GRANT SELECT, INSERT ON payouts TO authenticated;
GRANT SELECT ON reviews TO anon, authenticated;
GRANT INSERT, UPDATE ON reviews TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON favorites TO authenticated;
GRANT SELECT, UPDATE ON notifications TO authenticated;
GRANT SELECT, INSERT ON disputes TO authenticated;
GRANT SELECT, INSERT, UPDATE ON conversations, messages TO authenticated;

ALTER DEFAULT PRIVILEGES IN SCHEMA public
  GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA public
  GRANT SELECT ON TABLES TO anon;

ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE pt_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE service_packages ENABLE ROW LEVEL SECURITY;
ALTER TABLE bookings ENABLE ROW LEVEL SECURITY;
ALTER TABLE payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE pt_earnings ENABLE ROW LEVEL SECURITY;
ALTER TABLE reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE favorites ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE disputes ENABLE ROW LEVEL SECURITY;
ALTER TABLE time_slots ENABLE ROW LEVEL SECURITY;
ALTER TABLE payouts ENABLE ROW LEVEL SECURITY;
ALTER TABLE platform_settings ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Public profiles read" ON profiles FOR SELECT
  USING (deleted_at IS NULL);
CREATE POLICY "Users insert own profile" ON profiles FOR INSERT
  WITH CHECK (auth.uid() = id);
CREATE POLICY "Users update own profile" ON profiles FOR UPDATE
  USING (auth.uid() = id);

CREATE POLICY "Active PT profiles public read" ON pt_profiles FOR SELECT
  USING (status = 'active');
CREATE POLICY "PT manage own profile" ON pt_profiles FOR ALL
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

CREATE POLICY "Active packages public read" ON service_packages FOR SELECT
  USING (status = 'active');
CREATE POLICY "PT manage own packages" ON service_packages FOR ALL
  USING (auth.uid() = pt_id)
  WITH CHECK (auth.uid() = pt_id);

CREATE POLICY "Users insert own bookings" ON bookings FOR INSERT
  WITH CHECK (auth.uid() = client_id);
CREATE POLICY "Clients select own bookings" ON bookings FOR SELECT
  USING (auth.uid() = client_id);
CREATE POLICY "PTs select own bookings" ON bookings FOR SELECT
  USING (auth.uid() = pt_id);
CREATE POLICY "Clients cancel own bookings" ON bookings FOR UPDATE
  USING (auth.uid() = client_id)
  WITH CHECK (
    auth.uid() = client_id
    AND status IN ('cancelled_by_client', 'refunded', 'disputed')
  );
CREATE POLICY "PTs update own bookings" ON bookings FOR UPDATE
  USING (auth.uid() = pt_id)
  WITH CHECK (auth.uid() = pt_id);

CREATE POLICY "Clients insert own payments" ON payments FOR INSERT
  WITH CHECK (auth.uid() = client_id);
CREATE POLICY "Booking parties read payments" ON payments FOR SELECT
  USING (
    auth.uid() = client_id OR
    auth.uid() IN (SELECT pt_id FROM bookings WHERE id = booking_id)
  );

CREATE POLICY "PT read own earnings" ON pt_earnings FOR SELECT
  USING (auth.uid() = pt_id);
CREATE POLICY "Public read approved reviews" ON reviews FOR SELECT
  USING (visibility = 'public' AND moderation_status = 'approved');
CREATE POLICY "Users insert own review" ON reviews FOR INSERT
  WITH CHECK (auth.uid() = client_id);
CREATE POLICY "PT respond to own reviews" ON reviews FOR UPDATE
  USING (auth.uid() = pt_id);
CREATE POLICY "Users manage own favorites" ON favorites FOR ALL
  USING (auth.uid() = client_id)
  WITH CHECK (auth.uid() = client_id);
CREATE POLICY "Users read own notifications" ON notifications FOR SELECT
  USING (auth.uid() = user_id);
CREATE POLICY "Users update own notifications" ON notifications FOR UPDATE
  USING (auth.uid() = user_id);
CREATE POLICY "Parties read own disputes" ON disputes FOR SELECT
  USING (auth.uid() IN (initiated_by, against_user_id));
CREATE POLICY "Parties insert disputes" ON disputes FOR INSERT
  WITH CHECK (auth.uid() = initiated_by);
CREATE POLICY "Read free slots" ON time_slots FOR SELECT
  USING (is_booked = FALSE);
CREATE POLICY "PT read own payouts" ON payouts FOR SELECT
  USING (auth.uid() = pt_id);
CREATE POLICY "PT request payouts" ON payouts FOR INSERT
  WITH CHECK (auth.uid() = pt_id);
CREATE POLICY "Public settings read" ON platform_settings FOR SELECT
  USING (is_public = TRUE);

CREATE OR REPLACE FUNCTION public.create_booking(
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
    price_cents, currency, platform_commission_percent,
    platform_commission_fixed_cents, pt_earnings_cents, status, payment_status
  ) VALUES (
    auth.uid(), v_slot.pt_id, v_slot.service_package_id, v_slot.start_at,
    v_slot.end_at, v_slot.timezone, p_price_cents, 'VND',
    p_platform_commission_percent, p_platform_commission_fixed_cents,
    p_pt_earnings_cents, 'pending', 'pending'
  ) RETURNING id INTO v_booking_id;

  UPDATE time_slots
  SET is_booked = TRUE, booking_id = v_booking_id
  WHERE id = p_slot_id;

  RETURN v_booking_id;
END;
$$;

REVOKE ALL ON FUNCTION public.create_booking(UUID, INT, DECIMAL, INT, INT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.create_booking(UUID, INT, DECIMAL, INT, INT) TO authenticated;

COMMIT;
