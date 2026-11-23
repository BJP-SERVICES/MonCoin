-- ============================================================
-- MOBI – Move In Living
-- Migration 001 : Schéma initial Phase 2
-- Base de données PostgreSQL sur Supabase
--
-- INSTRUCTIONS :
-- Exécutez ce script dans l'éditeur SQL de votre projet Supabase.
-- Dashboard → SQL Editor → New query → Collez et exécutez.
-- ============================================================

-- ── Extensions nécessaires ──────────────────────────────────
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";   -- Recherche plein-texte


-- ============================================================
-- TABLE : profiles
-- Étend auth.users avec les informations publiques du profil.
-- Créée automatiquement via trigger à l'inscription.
-- ============================================================
CREATE TABLE IF NOT EXISTS public.profiles (
  id              UUID        PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  username        TEXT        UNIQUE NOT NULL,
  display_name    TEXT        NOT NULL,
  bio             TEXT,
  avatar_url      TEXT,
  city            TEXT        DEFAULT '',
  country         TEXT        DEFAULT 'CM',
  website         TEXT,
  created_at      TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  updated_at      TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  is_active       BOOLEAN     DEFAULT TRUE NOT NULL,
  is_verified     BOOLEAN     DEFAULT FALSE NOT NULL,
  role            TEXT        DEFAULT 'member' NOT NULL
                              CHECK (role IN ('member', 'moderator', 'super_admin')),

  CONSTRAINT username_format
    CHECK (username ~ '^[a-zA-Z0-9_]{3,30}$'),
  CONSTRAINT display_name_length
    CHECK (char_length(display_name) BETWEEN 2 AND 50),
  CONSTRAINT bio_length
    CHECK (bio IS NULL OR char_length(bio) <= 300)
);

-- Index pour recherche rapide par username
CREATE INDEX IF NOT EXISTS idx_profiles_username  ON public.profiles (username);
CREATE INDEX IF NOT EXISTS idx_profiles_city      ON public.profiles (city);
CREATE INDEX IF NOT EXISTS idx_profiles_is_active ON public.profiles (is_active);


-- ============================================================
-- TABLE : categories
-- Catégories de lieux (restaurant, hôtel, plage...).
-- Données de référence, peuplées via seed ci-dessous.
-- ============================================================
CREATE TABLE IF NOT EXISTS public.categories (
  id          SERIAL      PRIMARY KEY,
  slug        TEXT        UNIQUE NOT NULL,
  name_fr     TEXT        NOT NULL,
  icon        TEXT        NOT NULL,
  color_hex   TEXT        NOT NULL DEFAULT '#FF6B35',
  sort_order  INTEGER     DEFAULT 0 NOT NULL,
  is_active   BOOLEAN     DEFAULT TRUE NOT NULL
);


-- ============================================================
-- TABLE : user_settings
-- Paramètres de confidentialité et notifications.
-- Créée automatiquement via trigger à l'inscription.
-- ============================================================
CREATE TABLE IF NOT EXISTS public.user_settings (
  user_id                   UUID        PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  show_location             BOOLEAN     DEFAULT FALSE NOT NULL,
  profile_public            BOOLEAN     DEFAULT TRUE  NOT NULL,
  allow_messages            BOOLEAN     DEFAULT TRUE  NOT NULL,
  notifications_likes       BOOLEAN     DEFAULT TRUE  NOT NULL,
  notifications_comments    BOOLEAN     DEFAULT TRUE  NOT NULL,
  notifications_follows     BOOLEAN     DEFAULT TRUE  NOT NULL,
  notifications_top_mobi    BOOLEAN     DEFAULT TRUE  NOT NULL,
  data_saver_mode           BOOLEAN     DEFAULT FALSE NOT NULL,
  autoplay_videos           BOOLEAN     DEFAULT TRUE  NOT NULL,
  language                  TEXT        DEFAULT 'fr'  NOT NULL,
  created_at                TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  updated_at                TIMESTAMPTZ DEFAULT NOW() NOT NULL
);


-- ============================================================
-- TABLE : followers
-- Relations de suivi entre utilisateurs.
-- Prête pour Phase 4 — interactions sociales.
-- ============================================================
CREATE TABLE IF NOT EXISTS public.followers (
  follower_id   UUID  NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  following_id  UUID  NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at    TIMESTAMPTZ DEFAULT NOW() NOT NULL,

  PRIMARY KEY (follower_id, following_id),
  CONSTRAINT no_self_follow CHECK (follower_id <> following_id)
);

CREATE INDEX IF NOT EXISTS idx_followers_follower   ON public.followers (follower_id);
CREATE INDEX IF NOT EXISTS idx_followers_following  ON public.followers (following_id);


-- ============================================================
-- TABLE : blocked_users
-- Blocage entre utilisateurs.
-- ============================================================
CREATE TABLE IF NOT EXISTS public.blocked_users (
  blocker_id  UUID  NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  blocked_id  UUID  NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at  TIMESTAMPTZ DEFAULT NOW() NOT NULL,

  PRIMARY KEY (blocker_id, blocked_id),
  CONSTRAINT no_self_block CHECK (blocker_id <> blocked_id)
);


-- ============================================================
-- FONCTIONS UTILITAIRES
-- ============================================================

-- Mise à jour automatique de updated_at
CREATE OR REPLACE FUNCTION public.update_updated_at()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$;

-- Trigger updated_at → profiles
CREATE OR REPLACE TRIGGER trg_profiles_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();

-- Trigger updated_at → user_settings
CREATE OR REPLACE TRIGGER trg_user_settings_updated_at
  BEFORE UPDATE ON public.user_settings
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();


-- ============================================================
-- TRIGGER : création automatique du profil à l'inscription
-- Appelé par Supabase Auth après chaque INSERT dans auth.users.
-- ============================================================
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public AS $$
DECLARE
  _username     TEXT;
  _display_name TEXT;
  _city         TEXT;
BEGIN
  -- Génération d'un username temporaire unique basé sur l'UUID
  _username     := 'mobi_' || lower(substring(NEW.id::text, 1, 8));
  _display_name := COALESCE(
    NEW.raw_user_meta_data->>'full_name',
    NEW.raw_user_meta_data->>'name',
    'Utilisateur MOBI'
  );
  _city := COALESCE(NEW.raw_user_meta_data->>'city', '');

  -- Insertion du profil
  INSERT INTO public.profiles (id, username, display_name, city)
  VALUES (NEW.id, _username, _display_name, _city)
  ON CONFLICT (id) DO NOTHING;

  -- Insertion des paramètres par défaut
  INSERT INTO public.user_settings (user_id)
  VALUES (NEW.id)
  ON CONFLICT (user_id) DO NOTHING;

  RETURN NEW;
END;
$$;

-- Attacher le trigger au moment de l'inscription
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();


-- ============================================================
-- FONCTION : vérification de l'unicité d'un username
-- Appelée depuis Flutter via rpc() pour vérifier avant soumission.
-- ============================================================
CREATE OR REPLACE FUNCTION public.is_username_available(p_username TEXT)
RETURNS BOOLEAN LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public AS $$
BEGIN
  RETURN NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE lower(username) = lower(p_username)
  );
END;
$$;

-- Exposer la fonction via l'API REST Supabase
GRANT EXECUTE ON FUNCTION public.is_username_available(TEXT) TO anon, authenticated;


-- ============================================================
-- FONCTION : statistiques du profil (compteurs)
-- Retourne followers, following, posts count en un seul appel.
-- ============================================================
CREATE OR REPLACE FUNCTION public.get_profile_stats(p_user_id UUID)
RETURNS TABLE (
  followers_count   BIGINT,
  following_count   BIGINT
) LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public AS $$
BEGIN
  RETURN QUERY
  SELECT
    (SELECT COUNT(*) FROM public.followers WHERE following_id = p_user_id) AS followers_count,
    (SELECT COUNT(*) FROM public.followers WHERE follower_id  = p_user_id) AS following_count;
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_profile_stats(UUID) TO anon, authenticated;


-- ============================================================
-- ROW LEVEL SECURITY (RLS)
-- Chaque table a ses propres politiques d'accès.
-- Les visiteurs anonymes peuvent lire. Les membres peuvent écrire.
-- ============================================================

-- ── profiles ────────────────────────────────────────────────
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- Lecture publique : tout le monde peut voir les profils actifs
CREATE POLICY "profiles_select_public"
  ON public.profiles FOR SELECT
  USING (is_active = TRUE);

-- Insertion : uniquement pour son propre profil (via trigger, mais aussi depuis Flutter)
CREATE POLICY "profiles_insert_own"
  ON public.profiles FOR INSERT
  WITH CHECK (auth.uid() = id);

-- Mise à jour : uniquement son propre profil
CREATE POLICY "profiles_update_own"
  ON public.profiles FOR UPDATE
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- Suppression : interdite (on désactive le profil via is_active = false)
CREATE POLICY "profiles_no_delete"
  ON public.profiles FOR DELETE
  USING (FALSE);


-- ── categories ──────────────────────────────────────────────
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;

-- Lecture publique
CREATE POLICY "categories_select_public"
  ON public.categories FOR SELECT
  USING (is_active = TRUE);

-- Modification : réservée aux super_admins (via service_role en Phase 8)
-- Les membres ne peuvent pas modifier les catégories


-- ── user_settings ───────────────────────────────────────────
ALTER TABLE public.user_settings ENABLE ROW LEVEL SECURITY;

-- Un utilisateur ne peut voir que ses propres paramètres
CREATE POLICY "user_settings_select_own"
  ON public.user_settings FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "user_settings_insert_own"
  ON public.user_settings FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "user_settings_update_own"
  ON public.user_settings FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);


-- ── followers ───────────────────────────────────────────────
ALTER TABLE public.followers ENABLE ROW LEVEL SECURITY;

-- Lecture publique (pour afficher les compteurs)
CREATE POLICY "followers_select_public"
  ON public.followers FOR SELECT
  USING (TRUE);

-- Insertion : uniquement si je suis le follower
CREATE POLICY "followers_insert_own"
  ON public.followers FOR INSERT
  WITH CHECK (auth.uid() = follower_id);

-- Suppression : uniquement si je suis le follower
CREATE POLICY "followers_delete_own"
  ON public.followers FOR DELETE
  USING (auth.uid() = follower_id);


-- ── blocked_users ───────────────────────────────────────────
ALTER TABLE public.blocked_users ENABLE ROW LEVEL SECURITY;

CREATE POLICY "blocked_users_select_own"
  ON public.blocked_users FOR SELECT
  USING (auth.uid() = blocker_id);

CREATE POLICY "blocked_users_insert_own"
  ON public.blocked_users FOR INSERT
  WITH CHECK (auth.uid() = blocker_id);

CREATE POLICY "blocked_users_delete_own"
  ON public.blocked_users FOR DELETE
  USING (auth.uid() = blocker_id);


-- ============================================================
-- STOCKAGE SUPABASE (Storage)
-- Buckets pour les avatars et les médias des publications.
-- À créer dans : Dashboard → Storage → New bucket
--
-- Bucket "avatars"  : public, 5 MB max, images seulement
-- Bucket "posts"    : public, 50 MB max, images + vidéos (Phase 3)
-- ============================================================

-- Bucket avatars (si vous utilisez l'API Storage via SQL)
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'avatars',
  'avatars',
  TRUE,
  5242880,  -- 5 MB
  ARRAY['image/jpeg', 'image/png', 'image/webp', 'image/gif']
)
ON CONFLICT (id) DO NOTHING;

-- Politiques RLS du bucket avatars
CREATE POLICY "avatars_select_public"
  ON storage.objects FOR SELECT
  USING (bucket_id = 'avatars');

CREATE POLICY "avatars_insert_own"
  ON storage.objects FOR INSERT
  WITH CHECK (
    bucket_id = 'avatars'
    AND auth.role() = 'authenticated'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

CREATE POLICY "avatars_update_own"
  ON storage.objects FOR UPDATE
  USING (
    bucket_id = 'avatars'
    AND auth.uid()::text = (storage.foldername(name))[1]
  );

CREATE POLICY "avatars_delete_own"
  ON storage.objects FOR DELETE
  USING (
    bucket_id = 'avatars'
    AND auth.uid()::text = (storage.foldername(name))[1]
  );


-- ============================================================
-- DONNÉES DE RÉFÉRENCE : categories
-- ============================================================
INSERT INTO public.categories (slug, name_fr, icon, color_hex, sort_order) VALUES
  ('restaurant',   'Restaurant',       '🍽️',  '#FF6B35', 1),
  ('hotel',        'Hôtel',            '🏨',  '#4ECDC4', 2),
  ('tourist_site', 'Site Touristique', '🏛️',  '#45B7D1', 3),
  ('beach',        'Plage',            '🏖️',  '#96CEB4', 4),
  ('relaxation',   'Détente & Spa',    '🧘',  '#DDA0DD', 5),
  ('bar',          'Bar',              '🍺',  '#F7DC6F', 6),
  ('nightclub',    'Discothèque',      '🎉',  '#BB8FCE', 7),
  ('leisure',      'Loisirs',          '🎢',  '#85C1E9', 8),
  ('nature',       'Nature',           '🌿',  '#82E0AA', 9),
  ('shopping',     'Shopping',         '🛍️',  '#F8C471', 10),
  ('sport',        'Sport',            '⚽',  '#EB984E', 11),
  ('other',        'Autre',            '📍',  '#AEB6BF', 12)
ON CONFLICT (slug) DO NOTHING;
