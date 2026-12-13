-- Integration tests for supabase/migrations/0016_cancel_booking_with_fee.sql.
--
-- Run against the minimal schema in 00_test_schema.sql:
--
--   psql -v ON_ERROR_STOP=1 -f supabase/tests/cancel_booking_with_fee_test.sql
--
-- Everything runs inside one transaction and is rolled back at the end, so the
-- script is safe to re-run against the same database.

\set ON_ERROR_STOP on

BEGIN;

CREATE OR REPLACE FUNCTION pg_temp.expect(condition BOOLEAN, message TEXT)
RETURNS VOID
LANGUAGE plpgsql
AS $$
BEGIN
  IF condition IS DISTINCT FROM TRUE THEN
    RAISE EXCEPTION 'ASSERTION FAILED: %', message;
  END IF;
  RAISE NOTICE 'PASS: %', message;
END;
$$;

INSERT INTO public.profiles (id, role) VALUES
  ('11111111-1111-1111-1111-111111111111', 'client'),
  ('22222222-2222-2222-2222-222222222222', 'pt'),
  ('33333333-3333-3333-3333-333333333333', 'client'),
  ('44444444-4444-4444-4444-444444444444', 'admin');

INSERT INTO public.platform_settings (key, value) VALUES
  ('cancellation_policy', '{"free_until_hours_before": 24, "late_fee_percent": 50}'::JSONB);

INSERT INTO public.bookings (
  id, client_id, pt_id, start_at, end_at, status, price_cents, payment_status
) VALUES
  -- Free cancellation window.
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
   '11111111-1111-1111-1111-111111111111',
   '22222222-2222-2222-2222-222222222222',
   NOW() + INTERVAL '48 hours', NOW() + INTERVAL '49 hours',
   'confirmed', 500000, 'held'),
  -- Late cancellation (50% fee).
  ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb',
   '11111111-1111-1111-1111-111111111111',
   '22222222-2222-2222-2222-222222222222',
   NOW() + INTERVAL '2 hours', NOW() + INTERVAL '3 hours',
   'confirmed', 500000, 'held'),
  -- Used by the rollback test.
  ('cccccccc-cccc-cccc-cccc-cccccccccccc',
   '11111111-1111-1111-1111-111111111111',
   '22222222-2222-2222-2222-222222222222',
   NOW() + INTERVAL '2 hours', NOW() + INTERVAL '3 hours',
   'confirmed', 500000, 'held'),
  -- Used by the authorization test.
  ('dddddddd-dddd-dddd-dddd-dddddddddddd',
   '11111111-1111-1111-1111-111111111111',
   '22222222-2222-2222-2222-222222222222',
   NOW() + INTERVAL '48 hours', NOW() + INTERVAL '49 hours',
   'confirmed', 500000, 'held'),
  -- Admin cancellation.
  ('eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee',
   '11111111-1111-1111-1111-111111111111',
   '22222222-2222-2222-2222-222222222222',
   NOW() + INTERVAL '48 hours', NOW() + INTERVAL '49 hours',
   'confirmed', 500000, 'held'),
  -- Full-fee cancellation when the policy is changed to 100%.
  ('ffffffff-ffff-ffff-ffff-ffffffffffff',
   '11111111-1111-1111-1111-111111111111',
   '22222222-2222-2222-2222-222222222222',
   NOW() + INTERVAL '2 hours', NOW() + INTERVAL '3 hours',
   'confirmed', 500000, 'held');

-- ---------------------------------------------------------------------------
-- 1. Free cancellation: booking + full refund commit together.
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_booking public.bookings;
  v_payment public.payments;
BEGIN
  PERFORM set_config('test.uid', '11111111-1111-1111-1111-111111111111', TRUE);

  SELECT * INTO v_booking
    FROM public.cancel_booking_with_fee(
      'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
      'client',
      'free_cancel'
    );

  PERFORM pg_temp.expect(
    v_booking.status = 'cancelled_by_client',
    'free cancellation sets cancelled_by_client'
  );
  PERFORM pg_temp.expect(
    v_booking.cancellation_fee_cents = 0,
    'free cancellation charges no fee'
  );
  PERFORM pg_temp.expect(
    v_booking.payment_status = 'refunded',
    'free cancellation marks the payment refunded'
  );
  PERFORM pg_temp.expect(
    v_booking.cancelled_by = '11111111-1111-1111-1111-111111111111'::UUID,
    'cancelled_by records the authenticated user UUID'
  );
  PERFORM pg_temp.expect(
    v_booking.cancellation_reason = 'free_cancel',
    'explicit cancellation reason is stored'
  );

  SELECT * INTO v_payment
    FROM public.payments
   WHERE booking_id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';

  PERFORM pg_temp.expect(
    v_payment.amount_cents = 500000,
    'free cancellation writes a full-price refund row'
  );
  PERFORM pg_temp.expect(
    v_payment.status = 'refunded' AND v_payment.pt_amount_cents = 0,
    'refund row is marked refunded with no PT amount'
  );
END;
$$;

DO $$
BEGIN
  PERFORM set_config('test.uid', '11111111-1111-1111-1111-111111111111', TRUE);

  BEGIN
    PERFORM public.cancel_booking_with_fee(
      'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
      'client'
    );
    RAISE EXCEPTION 'ASSERTION FAILED: a cancelled booking was cancelled twice';
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLERRM NOT LIKE '%cannot be cancelled%' THEN
        RAISE;
      END IF;
      RAISE NOTICE 'PASS: double cancellation is rejected';
  END;

  PERFORM pg_temp.expect(
    (SELECT COUNT(*) FROM public.payments
      WHERE booking_id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa') = 1,
    'double cancellation does not create a second refund row'
  );
END;
$$;

-- ---------------------------------------------------------------------------
-- 2. Late cancellation: 50% fee and matching refund.
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_booking public.bookings;
  v_payment public.payments;
BEGIN
  PERFORM set_config('test.uid', '11111111-1111-1111-1111-111111111111', TRUE);

  SELECT * INTO v_booking
    FROM public.cancel_booking_with_fee(
      'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb',
      'client'
    );

  PERFORM pg_temp.expect(
    v_booking.cancellation_fee_cents = 250000,
    'late cancellation charges 50% of the price'
  );
  PERFORM pg_temp.expect(
    v_booking.cancellation_reason = 'late_cancel',
    'late cancellation stores the generated reason code'
  );

  SELECT * INTO v_payment
    FROM public.payments
   WHERE booking_id = 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb';

  PERFORM pg_temp.expect(
    v_payment.amount_cents = 250000,
    'late cancellation refunds the remaining 50%'
  );
  PERFORM pg_temp.expect(
    v_payment.platform_commission_cents = 250000,
    'refund row records the retained fee'
  );
END;
$$;

-- ---------------------------------------------------------------------------
-- 3. Admin cancellation: no fee, full refund.
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_booking public.bookings;
BEGIN
  PERFORM set_config('test.uid', '44444444-4444-4444-4444-444444444444', TRUE);

  SELECT * INTO v_booking
    FROM public.cancel_booking_with_fee(
      'eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee',
      'admin'
    );

  PERFORM pg_temp.expect(
    v_booking.status = 'cancelled_by_admin',
    'admin cancellation sets cancelled_by_admin'
  );
  PERFORM pg_temp.expect(
    v_booking.cancellation_fee_cents = 0,
    'admin cancellation charges no fee'
  );
  PERFORM pg_temp.expect(
    v_booking.cancellation_reason = 'admin_cancel',
    'admin cancellation stores the generated reason code'
  );
END;
$$;

-- ---------------------------------------------------------------------------
-- 4. Authorization: other users and wrong roles are rejected.
-- ---------------------------------------------------------------------------
DO $$
BEGIN
  PERFORM set_config('test.uid', '33333333-3333-3333-3333-333333333333', TRUE);

  BEGIN
    PERFORM public.cancel_booking_with_fee(
      'dddddddd-dddd-dddd-dddd-dddddddddddd',
      'client'
    );
    RAISE EXCEPTION 'ASSERTION FAILED: a different client cancelled the booking';
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLERRM NOT LIKE '%not allowed%' THEN
        RAISE;
      END IF;
      RAISE NOTICE 'PASS: another client cannot cancel the booking';
  END;

  PERFORM set_config('test.uid', '11111111-1111-1111-1111-111111111111', TRUE);

  BEGIN
    PERFORM public.cancel_booking_with_fee(
      'dddddddd-dddd-dddd-dddd-dddddddddddd',
      'pt'
    );
    RAISE EXCEPTION 'ASSERTION FAILED: the client cancelled as the PT';
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLERRM NOT LIKE '%not allowed%' THEN
        RAISE;
      END IF;
      RAISE NOTICE 'PASS: the client cannot cancel as the PT';
  END;

  PERFORM pg_temp.expect(
    (SELECT status FROM public.bookings
      WHERE id = 'dddddddd-dddd-dddd-dddd-dddddddddddd') = 'confirmed',
    'rejected cancellations leave the booking untouched'
  );
END;
$$;

-- ---------------------------------------------------------------------------
-- 5. Atomicity: a failing refund INSERT rolls the booking UPDATE back too.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.test_fail_refund_payment()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  RAISE EXCEPTION 'simulated payment insert failure';
END;
$$;

CREATE TRIGGER test_fail_refund_payment
BEFORE INSERT ON public.payments
FOR EACH ROW EXECUTE FUNCTION public.test_fail_refund_payment();

DO $$
DECLARE
  v_status public.booking_status;
  v_fee INT;
  v_payment_status public.payment_status;
BEGIN
  PERFORM set_config('test.uid', '11111111-1111-1111-1111-111111111111', TRUE);

  BEGIN
    PERFORM public.cancel_booking_with_fee(
      'cccccccc-cccc-cccc-cccc-cccccccccccc',
      'client',
      'must_rollback'
    );
    RAISE EXCEPTION 'ASSERTION FAILED: the refund insert unexpectedly succeeded';
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLERRM NOT LIKE '%simulated payment insert failure%' THEN
        RAISE;
      END IF;
      RAISE NOTICE 'PASS: refund insert failure aborts the cancellation';
  END;

  SELECT status, cancellation_fee_cents, payment_status
    INTO v_status, v_fee, v_payment_status
    FROM public.bookings
   WHERE id = 'cccccccc-cccc-cccc-cccc-cccccccccccc';

  PERFORM pg_temp.expect(
    v_status = 'confirmed',
    'failing payment insert rolls the booking status back'
  );
  PERFORM pg_temp.expect(
    COALESCE(v_fee, 0) = 0,
    'failing payment insert rolls the fee fields back'
  );
  PERFORM pg_temp.expect(
    v_payment_status = 'held',
    'failing payment insert rolls payment_status back'
  );
  PERFORM pg_temp.expect(
    (SELECT COUNT(*) FROM public.payments
      WHERE booking_id = 'cccccccc-cccc-cccc-cccc-cccccccccccc') = 0,
    'no partial refund row survives the failed transaction'
  );
END;
$$;

DROP TRIGGER test_fail_refund_payment ON public.payments;
DROP FUNCTION public.test_fail_refund_payment();

-- ---------------------------------------------------------------------------
-- 6. Full-fee cancellation: no refund row, payment stays held.
-- ---------------------------------------------------------------------------
UPDATE public.platform_settings
   SET value = '{"free_until_hours_before": 24, "late_fee_percent": 100}'::JSONB
 WHERE key = 'cancellation_policy';

DO $$
DECLARE
  v_booking public.bookings;
BEGIN
  PERFORM set_config('test.uid', '11111111-1111-1111-1111-111111111111', TRUE);

  SELECT * INTO v_booking
    FROM public.cancel_booking_with_fee(
      'ffffffff-ffff-ffff-ffff-ffffffffffff',
      'client'
    );

  PERFORM pg_temp.expect(
    v_booking.cancellation_fee_cents = 500000,
    '100% policy charges the full price'
  );
  PERFORM pg_temp.expect(
    v_booking.payment_status = 'held',
    'full-fee cancellation keeps the payment held'
  );
  PERFORM pg_temp.expect(
    (SELECT COUNT(*) FROM public.payments
      WHERE booking_id = 'ffffffff-ffff-ffff-ffff-ffffffffffff') = 0,
    'full-fee cancellation writes no refund row'
  );
END;
$$;

ROLLBACK;
