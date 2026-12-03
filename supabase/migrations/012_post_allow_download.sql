-- ============================================================
-- MonCoin - Migration 012 : Option d'autorisation d'enregistrement vidéo
-- ============================================================

ALTER TABLE public.posts
  ADD COLUMN IF NOT EXISTS allow_download BOOLEAN NOT NULL DEFAULT TRUE;
