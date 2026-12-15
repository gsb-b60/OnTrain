# OnTrain database schema

The canonical schema is now maintained as versioned Supabase migrations:

- `supabase/migrations/0001_initial_schema.sql` — baseline tables, enums,
  indexes, booking RPC, triggers and default settings.
- `supabase/migrations/0002_security_and_booking.sql` — grants, RLS policies and
  the complete atomic booking access boundary.
- `supabase/migrations/0013_request_payout.sql` onward — incremental production
  changes.

This file remains as a short navigation note for existing links. Do not edit it
as a second copy of the DDL; add a numbered migration for schema changes.

For local function tests, use the minimal fixture in
`supabase/tests/00_test_schema.sql` followed by the migration under test.
