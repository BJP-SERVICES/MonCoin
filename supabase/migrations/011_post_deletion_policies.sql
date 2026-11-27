-- ============================================================
-- MOBI - Migration 011 : Politiques et fonctions de suppression des publications
-- Phase 9 : Suppression des publications par l'auteur et les administrateurs
-- ============================================================

-- 1. RLS : Permettre aux modérateurs et super_admins de supprimer n'importe quelle publication
DROP POLICY IF EXISTS "posts_delete_mod_admin" ON public.posts;
CREATE POLICY "posts_delete_mod_admin" ON public.posts
  FOR DELETE TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE profiles.id = auth.uid()
        AND profiles.role IN ('moderator', 'super_admin')
    )
  );

-- 2. RLS : Permettre aux modérateurs et super_admins de supprimer les médias associés
DROP POLICY IF EXISTS "post_media_delete_mod_admin" ON public.post_media;
CREATE POLICY "post_media_delete_mod_admin" ON public.post_media
  FOR DELETE TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE profiles.id = auth.uid()
        AND profiles.role IN ('moderator', 'super_admin')
    )
  );

-- 3. Fonction RPC sécurisée pour la suppression administrative
CREATE OR REPLACE FUNCTION public.admin_delete_post(p_post_id UUID)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_role TEXT;
BEGIN
    SELECT role INTO v_role FROM public.profiles WHERE id = auth.uid();
    IF v_role NOT IN ('moderator', 'super_admin') THEN
        RAISE EXCEPTION 'Accès refusé : modérateur ou administrateur requis.';
    END IF;

    DELETE FROM public.posts WHERE id = p_post_id;
END;
$$;
