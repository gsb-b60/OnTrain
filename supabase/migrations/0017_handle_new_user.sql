-- Bootstrap a profiles row for every new auth user.
--
-- Email/password signup used to insert the profile from the client, which
-- failed when email confirmation was enabled (no session, so RLS rejected the
-- insert). OAuth sign-in never ran that code at all, leaving the account with
-- no profile row and breaking Authrepo.getCurrentUser(). Creating the row in a
-- SECURITY DEFINER trigger covers both flows.
--
-- The app passes full_name, role and date_of_birth in the signUp metadata. The
-- trigger clamps role to client/pt so a caller cannot self-assign admin.

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_full_name TEXT;
  v_role public.user_role;
  v_dob DATE;
BEGIN
  v_full_name := COALESCE(
    NULLIF(NEW.raw_user_meta_data->>'full_name', ''),
    NULLIF(NEW.raw_user_meta_data->>'name', ''),
    NULLIF(split_part(COALESCE(NEW.email, ''), '@', 1), '')
  );

  v_role := CASE
    WHEN NEW.raw_user_meta_data->>'role' = 'pt' THEN 'pt'::public.user_role
    ELSE 'client'::public.user_role
  END;

  IF COALESCE(NEW.raw_user_meta_data->>'date_of_birth', '')
       ~ '^\d{4}-\d{2}-\d{2}$' THEN
    v_dob := (NEW.raw_user_meta_data->>'date_of_birth')::date;
  END IF;

  INSERT INTO public.profiles (
    id, email, full_name, avatar_url, role, date_of_birth,
    timezone, locale, is_verified
  ) VALUES (
    NEW.id,
    COALESCE(NEW.email, ''),
    v_full_name,
    COALESCE(NEW.raw_user_meta_data->>'avatar_url',
             NEW.raw_user_meta_data->>'picture'),
    v_role,
    v_dob,
    'Asia/Ho_Chi_Minh',
    'vi',
    NEW.email_confirmed_at IS NOT NULL
  )
  ON CONFLICT (id) DO NOTHING;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Backfill accounts that predate the trigger. Four auth users currently lack
-- a profile; they are created as clients with an email-derived display name.
INSERT INTO public.profiles (
  id, email, full_name, avatar_url, role, timezone, locale, is_verified
)
SELECT
  u.id,
  COALESCE(u.email, ''),
  COALESCE(
    NULLIF(u.raw_user_meta_data->>'full_name', ''),
    NULLIF(u.raw_user_meta_data->>'name', ''),
    NULLIF(split_part(COALESCE(u.email, ''), '@', 1), '')
  ),
  COALESCE(u.raw_user_meta_data->>'avatar_url',
           u.raw_user_meta_data->>'picture'),
  'client'::public.user_role,
  'Asia/Ho_Chi_Minh',
  'vi',
  u.email_confirmed_at IS NOT NULL
FROM auth.users u
LEFT JOIN public.profiles p ON p.id = u.id
WHERE p.id IS NULL;
