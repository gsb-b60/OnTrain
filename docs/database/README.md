# Database SQL

Production schema and application security changes are versioned in
`supabase/migrations/`. Apply those migrations with the Supabase CLI rather
than running the files in this directory manually.

The SQL files here are retained as historical/reference material for seed data
and environment-specific setup. They are not the migration source of truth.

- `db-seed-slots.sql` — local/demo slot data.
- `db-test-accounts.local.sql.example` — template for local/test account
  setup. Copy it to the gitignored `db-test-accounts.local.sql`, fill in a
  throwaway password there, and never commit the copy or use production
  credentials in migrations.
- `db-config.sql` — legacy consolidated grants/RLS/RPC reference. New changes
  must be added as numbered migrations instead.
