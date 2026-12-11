-- Minimal schema used by the database-function tests in this directory.
--
-- It contains only the enums, tables and auth stub that the functions under
-- test touch. Run it against a throwaway PostgreSQL database, then apply the
-- migration(s) you want to exercise, then run the matching *_test.sql file.
--
--   psql -v ON_ERROR_STOP=1 -f supabase/tests/00_test_schema.sql
--   psql -v ON_ERROR_STOP=1 -f supabase/migrations/0016_cancel_booking_with_fee.sql
--   psql -v ON_ERROR_STOP=1 -f supabase/tests/cancel_booking_with_fee_test.sql

DROP SCHEMA IF EXISTS public CASCADE;
DROP SCHEMA IF EXISTS auth CASCADE;

CREATE SCHEMA public;
CREATE SCHEMA auth;

GRANT USAGE ON SCHEMA public TO PUBLIC;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN
    EXECUTE 'CREATE ROLE authenticated NOLOGIN';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN
    EXECUTE 'CREATE ROLE anon NOLOGIN';
  END IF;
END;
$$;

-- Supabase provides auth.uid(); the test harness reads it from a GUC instead.
CREATE OR REPLACE FUNCTION auth.uid()
RETURNS UUID
LANGUAGE SQL
STABLE
AS $$
  SELECT NULLIF(current_setting('test.uid', TRUE), '')::UUID;
$$;

CREATE TYPE public.user_role AS ENUM ('client', 'pt', 'admin');

CREATE TYPE public.booking_status AS ENUM (
  'pending',
  'confirmed',
  'in_progress',
  'completed',
  'cancelled_by_client',
  'cancelled_by_pt',
  'cancelled_by_admin',
  'no_show_client',
  'no_show_pt',
  'disputed',
  'refunded'
);

CREATE TYPE public.payment_status AS ENUM (
  'pending',
  'held',
  'released',
  'refunded',
  'failed',
  'disputed'
);

CREATE TYPE public.payment_method AS ENUM (
  'card',
  'bank_transfer',
  'wallet',
  'stripe',
  'paypal'
);

CREATE TABLE public.profiles (
  id UUID PRIMARY KEY,
  role public.user_role NOT NULL DEFAULT 'client',
  full_name TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE public.platform_settings (
  key TEXT PRIMARY KEY,
  value JSONB NOT NULL
);

CREATE TABLE public.bookings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  client_id UUID NOT NULL REFERENCES public.profiles(id),
  pt_id UUID NOT NULL REFERENCES public.profiles(id),
  start_at TIMESTAMPTZ NOT NULL,
  end_at TIMESTAMPTZ NOT NULL,
  status public.booking_status NOT NULL DEFAULT 'pending',
  price_cents INT NOT NULL CHECK (price_cents >= 0),
  payment_status public.payment_status NOT NULL DEFAULT 'pending',
  cancelled_at TIMESTAMPTZ,
  cancelled_by UUID REFERENCES public.profiles(id),
  cancellation_reason TEXT,
  cancellation_fee_cents INT DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE public.payments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_id UUID NOT NULL REFERENCES public.bookings(id),
  client_id UUID NOT NULL REFERENCES public.profiles(id),
  amount_cents INT NOT NULL CHECK (amount_cents > 0),
  platform_commission_cents INT NOT NULL DEFAULT 0,
  pt_amount_cents INT NOT NULL DEFAULT 0,
  payment_method public.payment_method NOT NULL,
  status public.payment_status NOT NULL DEFAULT 'pending',
  external_payment_id TEXT,
  refunded_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
