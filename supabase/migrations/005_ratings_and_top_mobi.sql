-- ============================================================
-- MOBI – MIGRATION PHASE 6 : NOTATIONS, AVIS & TOP MOBI
-- ============================================================

-- 1. Ajout des colonnes de score sur la table places
ALTER TABLE public.places 
  ADD COLUMN IF NOT EXISTS average_rating NUMERIC(3,2) DEFAULT 0.00 NOT NULL,
  ADD COLUMN IF NOT EXISTS reviews_count  INT          DEFAULT 0    NOT NULL;

CREATE INDEX IF NOT EXISTS idx_places_average_rating ON public.places (average_rating DESC);
CREATE INDEX IF NOT EXISTS idx_places_reviews_count  ON public.places (reviews_count DESC);

-- 2. Table des avis et notations (place_ratings)
CREATE TABLE IF NOT EXISTS public.place_ratings (
  id              UUID              PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id         UUID              NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  place_id        UUID              NOT NULL REFERENCES public.places(id) ON DELETE CASCADE,
  rating          INT               NOT NULL CHECK (rating >= 1 AND rating <= 5),
  review_text     TEXT,
  created_at      TIMESTAMPTZ       DEFAULT NOW() NOT NULL,
  updated_at      TIMESTAMPTZ       DEFAULT NOW() NOT NULL,

  CONSTRAINT unique_user_place_rating UNIQUE (user_id, place_id)
);

CREATE INDEX IF NOT EXISTS idx_place_ratings_place ON public.place_ratings (place_id);
CREATE INDEX IF NOT EXISTS idx_place_ratings_user  ON public.place_ratings (user_id);

-- 3. Fonction PL/pgSQL & Trigger de mise à jour automatique des moyennes
CREATE OR REPLACE FUNCTION public.update_place_rating_stats()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  _place_id UUID;
  _avg_rating NUMERIC(3,2);
  _count INT;
BEGIN
  IF TG_OP = 'DELETE' THEN
    _place_id := OLD.place_id;
  ELSE
    _place_id := NEW.place_id;
  END IF;

  SELECT 
    COALESCE(ROUND(AVG(rating)::numeric, 2), 0.00),
    COUNT(*)
  INTO _avg_rating, _count
  FROM public.place_ratings
  WHERE place_id = _place_id;

  UPDATE public.places
  SET 
    average_rating = _avg_rating,
    reviews_count  = _count,
    updated_at     = NOW()
  WHERE id = _place_id;

  RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_place_rating_stats ON public.place_ratings;
CREATE TRIGGER trg_place_rating_stats
  AFTER INSERT OR UPDATE OR DELETE ON public.place_ratings
  FOR EACH ROW EXECUTE FUNCTION public.update_place_rating_stats();

-- 4. Sécurité Row Level Security (RLS)
ALTER TABLE public.place_ratings ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Les avis et notes sont publics en lecture" ON public.place_ratings;
CREATE POLICY "Les avis et notes sont publics en lecture"
  ON public.place_ratings FOR SELECT
  USING (true);

DROP POLICY IF EXISTS "Seuls les membres connectés peuvent noter un lieu" ON public.place_ratings;
CREATE POLICY "Seuls les membres connectés peuvent noter un lieu"
  ON public.place_ratings FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Un utilisateur peut modifier sa propre note" ON public.place_ratings;
CREATE POLICY "Un utilisateur peut modifier sa propre note"
  ON public.place_ratings FOR UPDATE
  TO authenticated
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Un utilisateur peut supprimer sa propre note" ON public.place_ratings;
CREATE POLICY "Un utilisateur peut supprimer sa propre note"
  ON public.place_ratings FOR DELETE
  TO authenticated
  USING (auth.uid() = user_id);
