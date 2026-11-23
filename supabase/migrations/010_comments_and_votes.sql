-- ============================================================
-- MOBI – MIGRATION 010 : CORRECTIFS ET VOTES COMMENTAIRES
-- ============================================================

-- 1. Ajout des colonnes de compteurs de votes sur public.comments si absentes
ALTER TABLE public.comments 
  ADD COLUMN IF NOT EXISTS upvotes_count INTEGER DEFAULT 0 NOT NULL,
  ADD COLUMN IF NOT EXISTS downvotes_count INTEGER DEFAULT 0 NOT NULL;

-- 2. Clé étrangère explicite vers public.profiles pour que PostgREST
--    puisse résoudre la jointure automatique `profiles(*)`
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'comments_user_id_profiles_fkey'
  ) THEN
    ALTER TABLE public.comments
      ADD CONSTRAINT comments_user_id_profiles_fkey
      FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
  END IF;
END $$;

-- 3. Table des votes sur les commentaires (pouces haut / bas)
CREATE TABLE IF NOT EXISTS public.comment_votes (
  id          UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
  comment_id  UUID        NOT NULL REFERENCES public.comments(id) ON DELETE CASCADE,
  user_id     UUID        NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  vote        SMALLINT    NOT NULL CHECK (vote IN (-1, 1)),
  created_at  TIMESTAMPTZ DEFAULT NOW() NOT NULL,

  CONSTRAINT unique_comment_user_vote UNIQUE (comment_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_comment_votes_comment ON public.comment_votes (comment_id);
CREATE INDEX IF NOT EXISTS idx_comment_votes_user ON public.comment_votes (user_id);

-- 4. Politiques Row Level Security (RLS) pour comment_votes
ALTER TABLE public.comment_votes ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Votes visibles par tous" ON public.comment_votes;
CREATE POLICY "Votes visibles par tous"
  ON public.comment_votes FOR SELECT
  USING (true);

DROP POLICY IF EXISTS "Vote inséré par l'utilisateur connecté" ON public.comment_votes;
CREATE POLICY "Vote inséré par l'utilisateur connecté"
  ON public.comment_votes FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Vote modifiable par son auteur" ON public.comment_votes;
CREATE POLICY "Vote modifiable par son auteur"
  ON public.comment_votes FOR UPDATE
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Vote supprimable par son auteur" ON public.comment_votes;
CREATE POLICY "Vote supprimable par son auteur"
  ON public.comment_votes FOR DELETE
  TO authenticated
  USING (auth.uid() = user_id);

-- 5. Politique UPDATE sur public.comments pour permettre la mise à jour des compteurs upvotes/downvotes
DROP POLICY IF EXISTS "Mise à jour compteurs commentaires" ON public.comments;
CREATE POLICY "Mise à jour compteurs commentaires"
  ON public.comments FOR UPDATE
  TO authenticated
  USING (true)
  WITH CHECK (true);
