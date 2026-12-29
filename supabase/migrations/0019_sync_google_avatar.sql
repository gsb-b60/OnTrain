-- Keep profiles.avatar_url populated from the Google OAuth profile picture.
--
-- handle_new_user (0017) already copies the picture for brand-new accounts, but
-- accounts that existed before the trigger never got one, and a Google account
-- linked to an existing email profile only updates raw_user_meta_data later.
-- A user-uploaded avatar stored in profiles.avatar_url always wins; the
-- provider picture is only written when the profile has no avatar yet, or when
-- the stored value still points at the previous provider picture.

UPDATE public.profiles p
SET avatar_url = COALESCE(
  NULLIF(u.raw_user_meta_data->>'avatar_url', ''),
  NULLIF(u.raw_user_meta_data->>'picture', '')
)
FROM auth.users u
WHERE u.id = p.id
  AND NULLIF(p.avatar_url, '') IS NULL
  AND COALESCE(
    NULLIF(u.raw_user_meta_data->>'avatar_url', ''),
    NULLIF(u.raw_user_meta_data->>'picture', '')
  ) IS NOT NULL;

CREATE OR REPLACE FUNCTION public.sync_google_avatar()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_old_avatar TEXT;
  v_new_avatar TEXT;
BEGIN
  v_old_avatar := COALESCE(
    NULLIF(OLD.raw_user_meta_data->>'avatar_url', ''),
    NULLIF(OLD.raw_user_meta_data->>'picture', '')
  );
  v_new_avatar := COALESCE(
    NULLIF(NEW.raw_user_meta_data->>'avatar_url', ''),
    NULLIF(NEW.raw_user_meta_data->>'picture', '')
  );

  IF v_new_avatar IS NULL OR v_new_avatar = v_old_avatar THEN
    RETURN NEW;
  END IF;

  UPDATE public.profiles
  SET avatar_url = v_new_avatar
  WHERE id = NEW.id
    AND (NULLIF(avatar_url, '') IS NULL OR avatar_url = v_old_avatar);

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_avatar_updated ON auth.users;
CREATE TRIGGER on_auth_user_avatar_updated
AFTER UPDATE OF raw_user_meta_data ON auth.users
FOR EACH ROW
EXECUTE FUNCTION public.sync_google_avatar();
