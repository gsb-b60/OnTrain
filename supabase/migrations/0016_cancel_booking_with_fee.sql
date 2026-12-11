-- Atomic cancellation: the booking status, fee fields and the refund ledger row
-- commit together, or not at all.
--
-- The client used to run UPDATE bookings -> INSERT payments -> UPDATE bookings
-- -> SELECT. A dropped connection or a failing step in the middle could leave a
-- cancelled booking without a refund row (the client was charged for a
-- cancelled session) or a refund row while the booking still looked active
-- (the slot could be double-booked).
--
-- Fee rules mirror lib/core/cancellation_policy.dart:
--   * admin cancellation          -> no fee
--   * >= free_until_hours_before  -> no fee
--   * later client/PT cancellation -> late_fee_percent of the price
-- The thresholds are read from platform_settings.cancellation_policy, falling
-- back to the same defaults as the Dart class (24h / 50%).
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

  -- Lock the row so two cancellations cannot interleave and refund twice.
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

  -- SECURITY DEFINER bypasses RLS, so re-check who may cancel this booking.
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

  -- Terminal states must not be cancelled again. This also makes a retry
  -- after a rolled-back attempt safe: the first successful write wins.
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
    -- TRUNC matches Dart's DateTime.difference(...).inHours, which truncates
    -- toward zero instead of flooring.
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
      booking_id,
      client_id,
      amount_cents,
      platform_commission_cents,
      pt_amount_cents,
      payment_method,
      status,
      external_payment_id,
      refunded_at
    ) VALUES (
      p_booking_id,
      v_booking.client_id,
      v_refund_cents,
      v_fee_cents,
      0,
      'stripe',
      'refunded',
      'refund_' || replace(gen_random_uuid()::TEXT, '-', ''),
      NOW()
    );
  END IF;

  RETURN v_booking;
END;
$$;

REVOKE ALL ON FUNCTION public.cancel_booking_with_fee(UUID, TEXT, TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.cancel_booking_with_fee(UUID, TEXT, TEXT) TO authenticated;
