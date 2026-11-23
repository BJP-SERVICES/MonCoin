-- ============================================================
-- MOBI – ÉTAPE 1 : TABLES, POLITIQUES RLS ET DONNÉES SEED
-- Ce script est compatible avec tous les parseurs SQL.
-- ============================================================

-- Extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";

-- 1. TABLE PROFILES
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

  CONSTRAINT username_format CHECK (username ~ '^[a-zA-Z0-9_]{3,30}$'),
  CONSTRAINT display_name_length CHECK (char_length(display_name) BETWEEN 2 AND 50),
  CONSTRAINT bio_length CHECK (bio IS NULL OR char_length(bio) <= 300)
);

CREATE INDEX IF NOT EXISTS idx_profiles_username  ON public.profiles (username);
CREATE INDEX IF NOT EXISTS idx_profiles_city      ON public.profiles (city);
CREATE INDEX IF NOT EXISTS idx_profiles_is_active ON public.profiles (is_active);

-- 2. TABLE CATEGORIES
CREATE TABLE IF NOT EXISTS public.categories (
  id          SERIAL      PRIMARY KEY,
  slug        TEXT        UNIQUE NOT NULL,
  name_fr     TEXT        NOT NULL,
  icon        TEXT        NOT NULL,
  color_hex   TEXT        NOT NULL DEFAULT '#FF6B35',
  sort_order  INTEGER     DEFAULT 0 NOT NULL,
  is_active   BOOLEAN     DEFAULT TRUE NOT NULL
);

-- 3. TABLE USER_SETTINGS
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

-- 4. TABLE FOLLOWERS
CREATE TABLE IF NOT EXISTS public.followers (
  follower_id   UUID  NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  following_id  UUID  NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at    TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  PRIMARY KEY (follower_id, following_id),
  CONSTRAINT no_self_follow CHECK (follower_id <> following_id)
);

CREATE INDEX IF NOT EXISTS idx_followers_follower   ON public.followers (follower_id);
CREATE INDEX IF NOT EXISTS idx_followers_following  ON public.followers (following_id);

-- 5. TABLE BLOCKED_USERS
CREATE TABLE IF NOT EXISTS public.blocked_users (
  blocker_id  UUID  NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  blocked_id  UUID  NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at  TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  PRIMARY KEY (blocker_id, blocked_id),
  CONSTRAINT no_self_block CHECK (blocker_id <> blocked_id)
);

-- 6. POLITIQUES RLS (Row Level Security)
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "profiles_select_public" ON public.profiles;
CREATE POLICY "profiles_select_public" ON public.profiles FOR SELECT USING (is_active = TRUE);

DROP POLICY IF EXISTS "profiles_insert_own" ON public.profiles;
CREATE POLICY "profiles_insert_own" ON public.profiles FOR INSERT WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "profiles_update_own" ON public.profiles;
CREATE POLICY "profiles_update_own" ON public.profiles FOR UPDATE USING (auth.uid() = id) WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "profiles_no_delete" ON public.profiles;
CREATE POLICY "profiles_no_delete" ON public.profiles FOR DELETE USING (FALSE);

ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "categories_select_public" ON public.categories;
CREATE POLICY "categories_select_public" ON public.categories FOR SELECT USING (is_active = TRUE);

ALTER TABLE public.user_settings ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "user_settings_select_own" ON public.user_settings;
CREATE POLICY "user_settings_select_own" ON public.user_settings FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "user_settings_insert_own" ON public.user_settings;
CREATE POLICY "user_settings_insert_own" ON public.user_settings FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "user_settings_update_own" ON public.user_settings;
CREATE POLICY "user_settings_update_own" ON public.user_settings FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

ALTER TABLE public.followers ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "followers_select_public" ON public.followers;
CREATE POLICY "followers_select_public" ON public.followers FOR SELECT USING (TRUE);

DROP POLICY IF EXISTS "followers_insert_own" ON public.followers;
CREATE POLICY "followers_insert_own" ON public.followers FOR INSERT WITH CHECK (auth.uid() = follower_id);

DROP POLICY IF EXISTS "followers_delete_own" ON public.followers;
CREATE POLICY "followers_delete_own" ON public.followers FOR DELETE USING (auth.uid() = follower_id);

ALTER TABLE public.blocked_users ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "blocked_users_select_own" ON public.blocked_users;
CREATE POLICY "blocked_users_select_own" ON public.blocked_users FOR SELECT USING (auth.uid() = blocker_id);

DROP POLICY IF EXISTS "blocked_users_insert_own" ON public.blocked_users;
CREATE POLICY "blocked_users_insert_own" ON public.blocked_users FOR INSERT WITH CHECK (auth.uid() = blocker_id);

DROP POLICY IF EXISTS "blocked_users_delete_own" ON public.blocked_users;
CREATE POLICY "blocked_users_delete_own" ON public.blocked_users FOR DELETE USING (auth.uid() = blocker_id);

-- 7. BUCKET DE STOCKAGE AVATARS
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'avatars',
  'avatars',
  TRUE,
  5242880,
  ARRAY['image/jpeg', 'image/png', 'image/webp', 'image/gif']
)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "avatars_select_public" ON storage.objects;
CREATE POLICY "avatars_select_public" ON storage.objects FOR SELECT USING (bucket_id = 'avatars');

DROP POLICY IF EXISTS "avatars_insert_own" ON storage.objects;
CREATE POLICY "avatars_insert_own" ON storage.objects FOR INSERT
WITH CHECK (
  bucket_id = 'avatars'
  AND auth.role() = 'authenticated'
  AND (storage.foldername(name))[1] = auth.uid()::text
);

DROP POLICY IF EXISTS "avatars_update_own" ON storage.objects;
CREATE POLICY "avatars_update_own" ON storage.objects FOR UPDATE
USING (
  bucket_id = 'avatars'
  AND auth.uid()::text = (storage.foldername(name))[1]
);

DROP POLICY IF EXISTS "avatars_delete_own" ON storage.objects;
CREATE POLICY "avatars_delete_own" ON storage.objects FOR DELETE
USING (
  bucket_id = 'avatars'
  AND auth.uid()::text = (storage.foldername(name))[1]
);

-- 8. DONNÉES INITIALES (CATEGORIES)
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
