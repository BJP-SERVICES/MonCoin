-- ============================================================
-- MonCoin – MIGRATION 014 : NOTIFICATIONS ABONNEMENTS & PUBLICATIONS
-- 1. Notifie automatiquement tous les abonnés lorsqu'un membre suivi
--    publie une nouvelle découverte.
-- 2. Notifie un membre lorsqu'un autre utilisateur s'abonne à son profil.
-- ============================================================

-- 1. Trigger : Nouvelle publication -> notifier les abonnés
CREATE OR REPLACE FUNCTION public.handle_new_post_notify_followers()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  _author_name TEXT;
BEGIN
  IF NEW.is_published IS DISTINCT FROM TRUE THEN
    RETURN NEW;
  END IF;

  SELECT display_name INTO _author_name
  FROM public.profiles
  WHERE id = NEW.user_id;

  INSERT INTO public.notifications (user_id, sender_id, type, title, body, data)
  SELECT
    f.follower_id,
    NEW.user_id,
    'follow',
    'Nouvelle publication',
    COALESCE(_author_name, 'Un membre suivi') || ' a publié : "' || substring(COALESCE(NEW.title, NEW.place_name, 'Découverte') from 1 for 55) || '"',
    jsonb_build_object('post_id', NEW.id, 'author_id', NEW.user_id)
  FROM public.followers f
  WHERE f.following_id = NEW.user_id
    AND f.follower_id != NEW.user_id;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_new_post_followers_notification ON public.posts;
CREATE TRIGGER trg_new_post_followers_notification
  AFTER INSERT ON public.posts
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_post_notify_followers();

-- 2. Trigger : Nouvel abonné -> notifier la personne suivie
CREATE OR REPLACE FUNCTION public.handle_new_follow_notify()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  _follower_name TEXT;
BEGIN
  IF NEW.follower_id = NEW.following_id THEN
    RETURN NEW;
  END IF;

  SELECT display_name INTO _follower_name
  FROM public.profiles
  WHERE id = NEW.follower_id;

  INSERT INTO public.notifications (user_id, sender_id, type, title, body, data)
  VALUES (
    NEW.following_id,
    NEW.follower_id,
    'follow',
    'Nouvel abonné !',
    COALESCE(_follower_name, 'Un membre MonCoin') || ' s''est abonné à votre profil.',
    jsonb_build_object('follower_id', NEW.follower_id)
  );

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_new_follow_notification ON public.followers;
CREATE TRIGGER trg_new_follow_notification
  AFTER INSERT ON public.followers
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_follow_notify();
