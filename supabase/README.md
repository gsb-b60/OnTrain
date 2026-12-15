# Supabase database

The numbered files in `migrations/` are the database source of truth. Apply
all migrations in numeric order with the Supabase CLI:

```bash
supabase db reset
supabase db push
```

The baseline starts at `0001_initial_schema.sql`; later files are incremental
changes. Do not put credentials, test accounts or demo seed data in migration
files.

SQL function tests in `tests/` use a deliberately small PostgreSQL fixture and
are run by CI independently of the full Supabase schema.
