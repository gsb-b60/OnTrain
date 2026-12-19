# Test Accounts

These accounts exist on the shared Supabase project for manual testing. **Passwords are not stored in this repository.** Ask the project owner for the current password (it is shared out of band), and rotate it in Supabase if it has ever been committed.

## Accounts

| Email | Role | Notes |
|---|---|---|
| `client1@test.com` | `client` | Test client for booking flows |
| `client2@test.com` | `client` | Second client for multi-user tests |
| `pt1.ontrain@gmail.com` | `pt` | Existing seeded PT (id: `11111111-1111-1111-1111-000000000001`) |
| `pt2.ontrain@gmail.com` … `pt36.ontrain@gmail.com` | `pt` | 36 seeded PT accounts in total |
| `admin@test.com` | `admin` | Platform admin for moderation/dispute resolution |

---

## How to Create Test Accounts

### Option 1: Via App (Recommended)
1. Launch app
2. Tap "Sign Up"
3. Enter email/password, select role
4. App calls `Authrepo.signUp()` → inserts into `profiles` table

### Option 2: Via Supabase Dashboard
1. Go to **Authentication → Users**
2. Click **Add User** → enter email/password
3. After user is created, go to **Table Editor → profiles**
4. Insert row with:
   ```json
   {
     "id": "<auth-user-id>",
     "email": "<same-email>",
     "full_name": "Test User",
     "role": "client",  // or "pt", "admin"
     "timezone": "Asia/Ho_Chi_Minh",
     "locale": "vi",
     "is_verified": true
   }
   ```

### Option 3: Via SQL (Bulk)
```sql
-- Run in Supabase SQL Editor. Keep the password out of git: replace the
-- placeholder below with a throwaway value you do not commit.
INSERT INTO auth.users (id, email, encrypted_password, email_confirmed_at, role, created_at, updated_at)
VALUES
  (gen_random_uuid(), 'client1@test.com', crypt('<local-test-password>', gen_salt('bf')), now(), 'authenticated', now(), now()),
  (gen_random_uuid(), 'pt1@test.com', crypt('<local-test-password>', gen_salt('bf')), now(), 'authenticated', now(), now());

-- Then insert profiles
INSERT INTO profiles (id, email, full_name, role, timezone, locale, is_verified)
SELECT id, email,
  CASE WHEN email LIKE 'pt%' THEN 'Test PT' ELSE 'Test Client' END,
  CASE WHEN email LIKE 'pt%' THEN 'pt' ELSE 'client' END,
  'Asia/Ho_Chi_Minh', 'vi', true
FROM auth.users
WHERE email IN ('client1@test.com', 'pt1@test.com');
```

The full seed template (PT profile, service packages and time slots) is
[`db-test-accounts.local.sql.example`](db-test-accounts.local.sql.example).
Copy it to the gitignored local file `docs/database/db-test-accounts.local.sql`,
replace the `<set-a-strong-password>` placeholder there, then run the copy. Never
commit the filled-in file.

```bash
cp docs/database/db-test-accounts.local.sql.example \
   docs/database/db-test-accounts.local.sql
```

---

## Seeded Data Reference

The live database already contains 36 PT accounts:
- Emails: `pt1.ontrain@gmail.com` through `pt36.ontrain@gmail.com`
- All have `role = 'pt'` in `profiles`
- All have corresponding `pt_profiles` rows with `status = 'active'`
- Sample PT (id `11111111-1111-1111-1111-000000000001`):
  - `full_name`: "Nguyễn Văn Hùng"
  - `headline`: "HLV Tăng Cơ & Giảm Mỡ Chuyên Nghiệp"
  - `city`: "Ho Chi Minh City"
  - `avg_rating`: 4.95
  - `total_reviews`: 38
  - `total_sessions_completed`: 240

Tables currently empty (will be populated during testing):
- `service_packages`
- `time_slots`
- `bookings`
- `payments`
- `reviews`
- `specialties`
