-- ============================================================
-- MOBI – MIGRATION PHASE 3 : PLACES, POSTS & POST_MEDIA
-- ============================================================

-- 1. TABLE PLACES (Lieux découverts)
CREATE TABLE IF NOT EXISTS public.places (
  id              UUID              PRIMARY KEY DEFAULT uuid_generate_v4(),
  name            TEXT              NOT NULL,
  category_id     INT               REFERENCES public.categories(id) ON DELETE SET NULL,
  city            TEXT              NOT NULL DEFAULT '',
  address         TEXT,
  latitude        DOUBLE PRECISION,
  longitude       DOUBLE PRECISION,
  created_by      UUID              REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at      TIMESTAMPTZ       DEFAULT NOW() NOT NULL,
  updated_at      TIMESTAMPTZ       DEFAULT NOW() NOT NULL,

  CONSTRAINT place_name_not_empty CHECK (char_length(trim(name)) >= 2)
);

CREATE INDEX IF NOT EXISTS idx_places_city ON public.places (city);
CREATE INDEX IF NOT EXISTS idx_places_category ON public.places (category_id);
CREATE INDEX IF NOT EXISTS idx_places_name ON public.places USING gin (name gin_trgm_ops);

-- 2. TABLE POSTS (Publications communautaires)
CREATE TABLE IF NOT EXISTS public.posts (
  id              UUID              PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id         UUID              NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  place_id        UUID              REFERENCES public.places(id) ON DELETE SET NULL,
  place_name      TEXT              NOT NULL,
  title           TEXT              NOT NULL,
  description     TEXT,
  city            TEXT              NOT NULL DEFAULT '',
  category_id     INT               REFERENCES public.categories(id) ON DELETE SET NULL,
  latitude        DOUBLE PRECISION,
  longitude       DOUBLE PRECISION,
  is_published    BOOLEAN           DEFAULT TRUE NOT NULL,
  views_count     INT               DEFAULT 0 NOT NULL,
  likes_count     INT               DEFAULT 0 NOT NULL,
  comments_count  INT               DEFAULT 0 NOT NULL,
  created_at      TIMESTAMPTZ       DEFAULT NOW() NOT NULL,
  updated_at      TIMESTAMPTZ       DEFAULT NOW() NOT NULL,

  CONSTRAINT post_title_not_empty CHECK (char_length(trim(title)) >= 3),
  CONSTRAINT post_place_name_not_empty CHECK (char_length(trim(place_name)) >= 2)
);

CREATE INDEX IF NOT EXISTS idx_posts_user ON public.posts (user_id);
CREATE INDEX IF NOT EXISTS idx_posts_place ON public.posts (place_id);
CREATE INDEX IF NOT EXISTS idx_posts_city ON public.posts (city);
CREATE INDEX IF NOT EXISTS idx_posts_created_at ON public.posts (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_posts_published ON public.posts (is_published);

-- 3. TABLE POST_MEDIA (Photos et vidéos attachées)
CREATE TABLE IF NOT EXISTS public.post_media (
  id                UUID              PRIMARY KEY DEFAULT uuid_generate_v4(),
  post_id           UUID              NOT NULL REFERENCES public.posts(id) ON DELETE CASCADE,
  media_type        TEXT              NOT NULL CHECK (media_type IN ('image', 'video')),
  url               TEXT              NOT NULL,
  thumbnail_url     TEXT,
  width             INT,
  height            INT,
  duration_seconds  INT,
  file_size_bytes   BIGINT,
  sort_order        INT               DEFAULT 0 NOT NULL,
  created_at        TIMESTAMPTZ       DEFAULT NOW() NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_post_media_post ON public.post_media (post_id);

-- 4. TRIGGERS UPDATED_AT
DROP TRIGGER IF EXISTS trg_places_updated_at ON public.places;
CREATE TRIGGER trg_places_updated_at
  BEFORE UPDATE ON public.places
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();

DROP TRIGGER IF EXISTS trg_posts_updated_at ON public.posts;
CREATE TRIGGER trg_posts_updated_at
  BEFORE UPDATE ON public.posts
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();

-- 5. POLITIQUES ROW LEVEL SECURITY (RLS)

-- RLS sur PLACES
ALTER TABLE public.places ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "places_select_public" ON public.places;
CREATE POLICY "places_select_public" ON public.places
  FOR SELECT USING (TRUE);

DROP POLICY IF EXISTS "places_insert_auth" ON public.places;
CREATE POLICY "places_insert_auth" ON public.places
  FOR INSERT WITH CHECK (auth.role() = 'authenticated');

DROP POLICY IF EXISTS "places_update_own" ON public.places;
CREATE POLICY "places_update_own" ON public.places
  FOR UPDATE USING (auth.uid() = created_by) WITH CHECK (auth.uid() = created_by);

-- RLS sur POSTS
ALTER TABLE public.posts ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "posts_select_public" ON public.posts;
CREATE POLICY "posts_select_public" ON public.posts
  FOR SELECT USING (is_published = TRUE);

DROP POLICY IF EXISTS "posts_insert_own" ON public.posts;
CREATE POLICY "posts_insert_own" ON public.posts
  FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "posts_update_own" ON public.posts;
CREATE POLICY "posts_update_own" ON public.posts
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "posts_delete_own" ON public.posts;
CREATE POLICY "posts_delete_own" ON public.posts
  FOR DELETE USING (auth.uid() = user_id);

-- RLS sur POST_MEDIA
ALTER TABLE public.post_media ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "post_media_select_public" ON public.post_media;
CREATE POLICY "post_media_select_public" ON public.post_media
  FOR SELECT USING (TRUE);

DROP POLICY IF EXISTS "post_media_insert_own" ON public.post_media;
CREATE POLICY "post_media_insert_own" ON public.post_media
  FOR INSERT WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.posts
      WHERE posts.id = post_media.post_id AND posts.user_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS "post_media_delete_own" ON public.post_media;
CREATE POLICY "post_media_delete_own" ON public.post_media
  FOR DELETE USING (
    EXISTS (
      SELECT 1 FROM public.posts
      WHERE posts.id = post_media.post_id AND posts.user_id = auth.uid()
    )
  );

-- 6. BUCKET DE STOCKAGE POSTS (Images et Vidéos)
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'posts',
  'posts',
  TRUE,
  52428800, -- 50 MB
  ARRAY[
    'image/jpeg', 'image/png', 'image/webp',
    'video/mp4', 'video/quicktime'
  ]
)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "posts_storage_select_public" ON storage.objects;
CREATE POLICY "posts_storage_select_public" ON storage.objects
  FOR SELECT USING (bucket_id = 'posts');

DROP POLICY IF EXISTS "posts_storage_insert_own" ON storage.objects;
CREATE POLICY "posts_storage_insert_own" ON storage.objects
  FOR INSERT WITH CHECK (
    bucket_id = 'posts'
    AND auth.role() = 'authenticated'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

DROP POLICY IF EXISTS "posts_storage_delete_own" ON storage.objects;
CREATE POLICY "posts_storage_delete_own" ON storage.objects
  FOR DELETE USING (
    bucket_id = 'posts'
    AND auth.uid()::text = (storage.foldername(name))[1]
  );
