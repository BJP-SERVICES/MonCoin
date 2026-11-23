-- ============================================================
-- MOBI - Migration 007 : Modération & Panneau Administrateur
-- ============================================================

-- 1. Table des signalements (reports)
CREATE TABLE IF NOT EXISTS public.reports (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    reporter_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    target_type VARCHAR(20) NOT NULL CHECK (target_type IN ('post', 'comment', 'place', 'user')),
    target_id TEXT NOT NULL,
    reason VARCHAR(50) NOT NULL CHECK (reason IN ('spam', 'inappropriate', 'scam', 'harassment', 'misinformation', 'other')),
    details TEXT,
    status VARCHAR(20) DEFAULT 'pending' NOT NULL CHECK (status IN ('pending', 'reviewed', 'resolved', 'dismissed')),
    moderator_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    moderator_notes TEXT,
    action_taken VARCHAR(50) DEFAULT 'none' CHECK (action_taken IN ('none', 'hidden', 'deleted', 'user_warned', 'user_suspended', 'user_banned')),
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
    resolved_at TIMESTAMPTZ
);

-- Index pour recherches rapides
CREATE INDEX IF NOT EXISTS idx_reports_status ON public.reports(status);
CREATE INDEX IF NOT EXISTS idx_reports_target ON public.reports(target_type, target_id);
CREATE INDEX IF NOT EXISTS idx_reports_reporter ON public.reports(reporter_id);

-- 2. Sécurité RLS
ALTER TABLE public.reports ENABLE ROW LEVEL SECURITY;

-- Les membres peuvent créer des signalements
CREATE POLICY "Les membres peuvent créer des signalements"
ON public.reports FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = reporter_id);

-- Les membres peuvent voir leurs propres signalements
CREATE POLICY "Les utilisateurs peuvent voir leurs signalements"
ON public.reports FOR SELECT
TO authenticated
USING (auth.uid() = reporter_id);

-- Les modérateurs et super_admins peuvent tout voir et modifier sur les signalements
CREATE POLICY "Les modérateurs peuvent voir tous les signalements"
ON public.reports FOR SELECT
TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM public.profiles
        WHERE id = auth.uid() AND role IN ('moderator', 'super_admin')
    )
);

CREATE POLICY "Les modérateurs peuvent mettre à jour les signalements"
ON public.reports FOR UPDATE
TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM public.profiles
        WHERE id = auth.uid() AND role IN ('moderator', 'super_admin')
    )
);

-- 3. Fonctions RPC d'administration sécurisées

-- Récupération des statistiques globales
CREATE OR REPLACE FUNCTION public.admin_get_stats()
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_role TEXT;
    v_users_count BIGINT;
    v_posts_count BIGINT;
    v_places_count BIGINT;
    v_pending_reports BIGINT;
BEGIN
    SELECT role INTO v_role FROM public.profiles WHERE id = auth.uid();
    IF v_role NOT IN ('moderator', 'super_admin') THEN
        RAISE EXCEPTION 'Accès refusé : privilèges insuffisants.';
    END IF;

    SELECT COUNT(*) INTO v_users_count FROM public.profiles;
    SELECT COUNT(*) INTO v_posts_count FROM public.posts;
    SELECT COUNT(*) INTO v_places_count FROM public.places;
    SELECT COUNT(*) INTO v_pending_reports FROM public.reports WHERE status = 'pending';

    RETURN jsonb_build_object(
        'users_count', v_users_count,
        'posts_count', v_posts_count,
        'places_count', v_places_count,
        'pending_reports_count', v_pending_reports
    );
END;
$$;

-- Masquer ou restaurer une publication
CREATE OR REPLACE FUNCTION public.admin_toggle_post_status(p_post_id UUID, p_is_published BOOLEAN)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_role TEXT;
BEGIN
    SELECT role INTO v_role FROM public.profiles WHERE id = auth.uid();
    IF v_role NOT IN ('moderator', 'super_admin') THEN
        RAISE EXCEPTION 'Accès refusé : modérateur requis.';
    END IF;

    UPDATE public.posts
    SET is_published = p_is_published,
        updated_at = timezone('utc'::text, now())
    WHERE id = p_post_id;
END;
$$;

-- Suspendre ou réactiver un utilisateur
CREATE OR REPLACE FUNCTION public.admin_toggle_user_status(p_user_id UUID, p_is_active BOOLEAN)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_role TEXT;
BEGIN
    SELECT role INTO v_role FROM public.profiles WHERE id = auth.uid();
    IF v_role NOT IN ('moderator', 'super_admin') THEN
        RAISE EXCEPTION 'Accès refusé : modérateur requis.';
    END IF;

    UPDATE public.profiles
    SET is_active = p_is_active,
        updated_at = timezone('utc'::text, now())
    WHERE id = p_user_id;
END;
$$;

-- Promouvoir un utilisateur (réservé aux super_admin)
CREATE OR REPLACE FUNCTION public.admin_update_user_role(p_user_id UUID, p_new_role TEXT)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_my_role TEXT;
BEGIN
    SELECT role INTO v_my_role FROM public.profiles WHERE id = auth.uid();
    IF v_my_role <> 'super_admin' THEN
        RAISE EXCEPTION 'Seul le Super Admin peut changer les rôles.';
    END IF;

    IF p_new_role NOT IN ('member', 'moderator', 'super_admin') THEN
        RAISE EXCEPTION 'Rôle invalide.';
    END IF;

    UPDATE public.profiles
    SET role = p_new_role,
        updated_at = timezone('utc'::text, now())
    WHERE id = p_user_id;
END;
$$;

-- Clôturer un signalement
CREATE OR REPLACE FUNCTION public.admin_resolve_report(
    p_report_id UUID,
    p_status TEXT,
    p_action TEXT,
    p_notes TEXT
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_role TEXT;
BEGIN
    SELECT role INTO v_role FROM public.profiles WHERE id = auth.uid();
    IF v_role NOT IN ('moderator', 'super_admin') THEN
        RAISE EXCEPTION 'Accès refusé : modérateur requis.';
    END IF;

    UPDATE public.reports
    SET status = p_status,
        action_taken = p_action,
        moderator_notes = p_notes,
        moderator_id = auth.uid(),
        resolved_at = timezone('utc'::text, now())
    WHERE id = p_report_id;
END;
$$;
