-- ============================================================
-- MOBI – MIGRATION PHASE 1 : CORRECTIONS FEED, PROFILS & AUTH
-- 1. Contrainte de clé étrangère posts -> profiles
-- 2. Fonction RPC get_profile_stats (publications, abonnés, abonnements)
-- 3. Trigger automatique de création de profil pour Google OAuth
-- ============================================================

-- 1. Clé étrangère posts.user_id -> profiles.id
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'fk_posts_profiles'
  ) THEN
    ALTER TABLE public.posts
      ADD CONSTRAINT fk_posts_profiles
      FOREIGN KEY (user_id) REFERENCES public.profiles(id)
      ON DELETE CASCADE;
  END IF;
END $$;

-- 2. Fonction RPC pour statistiques réelles de profil
CREATE OR REPLACE FUNCTION public.get_profile_stats(p_user_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_posts INT;
  v_followers INT;
  v_following INT;
BEGIN
  SELECT COUNT(*) INTO v_posts
  FROM public.posts
  WHERE user_id = p_user_id AND is_published = TRUE;

  SELECT COUNT(*) INTO v_followers
  FROM public.followers
  WHERE following_id = p_user_id;

  SELECT COUNT(*) INTO v_following
  FROM public.followers
  WHERE follower_id = p_user_id;

  RETURN jsonb_build_object(
    'posts_count', COALESCE(v_posts, 0),
    'followers_count', COALESCE(v_followers, 0),
    'following_count', COALESCE(v_following, 0)
  );
END;
$$;

-- 3. Amélioration du trigger de création de profil à l'inscription (Email & Google OAuth)
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_username TEXT;
  v_display_name TEXT;
  v_avatar_url TEXT;
BEGIN
  -- Déduire le nom depuis les métadonnées Google ou auth
  v_display_name := COALESCE(
    NEW.raw_user_meta_data->>'full_name',
    NEW.raw_user_meta_data->>'name',
    SPLIT_PART(NEW.email, '@', 1),
    'Membre MOBI'
  );

  v_avatar_url := COALESCE(
    NEW.raw_user_meta_data->>'avatar_url',
    NEW.raw_user_meta_data->>'picture'
  );

  -- Générer un nom d'utilisateur unique propre
  v_username := 'user_' || SUBSTRING(REPLACE(NEW.id::TEXT, '-', ''), 1, 8);

  INSERT INTO public.profiles (
    id,
    username,
    display_name,
    avatar_url,
    city,
    country,
    created_at,
    updated_at
  ) VALUES (
    NEW.id,
    v_username,
    v_display_name,
    v_avatar_url,
    '',
    'CM',
    NOW(),
    NOW()
  )
  ON CONFLICT (id) DO UPDATE
  SET
    display_name = COALESCE(public.profiles.display_name, EXCLUDED.display_name),
    avatar_url = COALESCE(public.profiles.avatar_url, EXCLUDED.avatar_url),
    updated_at = NOW();

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();
