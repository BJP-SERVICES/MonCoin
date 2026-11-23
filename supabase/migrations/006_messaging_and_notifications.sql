-- ============================================================
-- MOBI – MIGRATION PHASE 7 : MESSAGERIE PRIVÉE & NOTIFICATIONS
-- ============================================================

-- 1. Table des conversations privées
CREATE TABLE IF NOT EXISTS public.conversations (
  id              UUID              PRIMARY KEY DEFAULT uuid_generate_v4(),
  created_at      TIMESTAMPTZ       DEFAULT NOW() NOT NULL,
  updated_at      TIMESTAMPTZ       DEFAULT NOW() NOT NULL
);

-- 2. Table des participants aux conversations (toujours 2 pour le chat 1-à-1)
CREATE TABLE IF NOT EXISTS public.conversation_participants (
  conversation_id UUID              NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
  user_id         UUID              NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  last_read_at    TIMESTAMPTZ       DEFAULT NOW() NOT NULL,

  PRIMARY KEY (conversation_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_conv_part_user ON public.conversation_participants (user_id);

-- 3. Table des messages privés
CREATE TABLE IF NOT EXISTS public.messages (
  id              UUID              PRIMARY KEY DEFAULT uuid_generate_v4(),
  conversation_id UUID              NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
  sender_id       UUID              NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  content         TEXT              NOT NULL,
  is_read         BOOLEAN           DEFAULT FALSE NOT NULL,
  created_at      TIMESTAMPTZ       DEFAULT NOW() NOT NULL,

  CONSTRAINT message_content_length CHECK (char_length(trim(content)) >= 1 AND char_length(content) <= 2000)
);

CREATE INDEX IF NOT EXISTS idx_messages_conversation ON public.messages (conversation_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_messages_sender ON public.messages (sender_id);

-- 4. Table des notifications in-app
CREATE TABLE IF NOT EXISTS public.notifications (
  id              UUID              PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id         UUID              NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  sender_id       UUID              REFERENCES auth.users(id) ON DELETE SET NULL,
  type            TEXT              NOT NULL CHECK (type IN ('like', 'comment', 'message', 'follow', 'system')),
  title           TEXT              NOT NULL,
  body            TEXT              NOT NULL,
  data            JSONB             DEFAULT '{}'::jsonb NOT NULL,
  is_read         BOOLEAN           DEFAULT FALSE NOT NULL,
  created_at      TIMESTAMPTZ       DEFAULT NOW() NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_notifications_user ON public.notifications (user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_notifications_unread ON public.notifications (user_id) WHERE is_read = FALSE;

-- 5. Triggers automatiques
-- Trigger A : Mise à jour de conversations.updated_at et notification lors d'un nouveau message
CREATE OR REPLACE FUNCTION public.handle_new_message()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  _recipient_id UUID;
  _sender_name TEXT;
BEGIN
  -- Mettre à jour l'heure de la conversation
  UPDATE public.conversations
  SET updated_at = NOW()
  WHERE id = NEW.conversation_id;

  -- Trouver le destinataire (l'autre participant)
  SELECT user_id INTO _recipient_id
  FROM public.conversation_participants
  WHERE conversation_id = NEW.conversation_id
    AND user_id != NEW.sender_id
  LIMIT 1;

  -- Récupérer le nom de l'expéditeur
  SELECT display_name INTO _sender_name
  FROM public.profiles
  WHERE id = NEW.sender_id;

  -- Créer la notification pour le destinataire
  IF _recipient_id IS NOT NULL THEN
    INSERT INTO public.notifications (user_id, sender_id, type, title, body, data)
    VALUES (
      _recipient_id,
      NEW.sender_id,
      'message',
      COALESCE(_sender_name, 'Un membre'),
      substring(NEW.content from 1 for 100),
      jsonb_build_object('conversation_id', NEW.conversation_id, 'message_id', NEW.id)
    );
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_new_message ON public.messages;
CREATE TRIGGER trg_new_message
  AFTER INSERT ON public.messages
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_message();

-- Trigger B : Notification lors d'un nouveau like
CREATE OR REPLACE FUNCTION public.handle_new_like()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  _post_author_id UUID;
  _liker_name TEXT;
  _post_title TEXT;
BEGIN
  SELECT user_id, title INTO _post_author_id, _post_title
  FROM public.posts
  WHERE id = NEW.post_id;

  IF _post_author_id IS NOT NULL AND _post_author_id != NEW.user_id THEN
    SELECT display_name INTO _liker_name
    FROM public.profiles
    WHERE id = NEW.user_id;

    INSERT INTO public.notifications (user_id, sender_id, type, title, body, data)
    VALUES (
      _post_author_id,
      NEW.user_id,
      'like',
      'Nouveau J''aime',
      COALESCE(_liker_name, 'Un membre') || ' a aimé votre publication "' || substring(_post_title from 1 for 40) || '"',
      jsonb_build_object('post_id', NEW.post_id)
    );
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_new_like_notification ON public.likes;
CREATE TRIGGER trg_new_like_notification
  AFTER INSERT ON public.likes
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_like();

-- Trigger C : Notification lors d'un nouveau commentaire
CREATE OR REPLACE FUNCTION public.handle_new_comment()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  _post_author_id UUID;
  _commenter_name TEXT;
  _post_title TEXT;
BEGIN
  SELECT user_id, title INTO _post_author_id, _post_title
  FROM public.posts
  WHERE id = NEW.post_id;

  IF _post_author_id IS NOT NULL AND _post_author_id != NEW.user_id THEN
    SELECT display_name INTO _commenter_name
    FROM public.profiles
    WHERE id = NEW.user_id;

    INSERT INTO public.notifications (user_id, sender_id, type, title, body, data)
    VALUES (
      _post_author_id,
      NEW.user_id,
      'comment',
      'Nouveau commentaire',
      COALESCE(_commenter_name, 'Un membre') || ' a commenté : "' || substring(NEW.content from 1 for 60) || '"',
      jsonb_build_object('post_id', NEW.post_id, 'comment_id', NEW.id)
    );
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_new_comment_notification ON public.comments;
CREATE TRIGGER trg_new_comment_notification
  AFTER INSERT ON public.comments
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_comment();

-- 6. Activation de Supabase Realtime pour messages et notifications
ALTER PUBLICATION supabase_realtime ADD TABLE public.messages;
ALTER PUBLICATION supabase_realtime ADD TABLE public.notifications;

-- 7. Politiques Row Level Security (RLS)
ALTER TABLE public.conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.conversation_participants ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

-- RLS Conversations
DROP POLICY IF EXISTS "Un membre voit ses propres conversations" ON public.conversations;
CREATE POLICY "Un membre voit ses propres conversations"
  ON public.conversations FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.conversation_participants
      WHERE conversation_id = public.conversations.id AND user_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS "Tout membre authentifié peut créer une conversation" ON public.conversations;
CREATE POLICY "Tout membre authentifié peut créer une conversation"
  ON public.conversations FOR INSERT
  TO authenticated
  WITH CHECK (true);

-- RLS Participants
DROP POLICY IF EXISTS "Participants visibles par les membres de la conversation" ON public.conversation_participants;
CREATE POLICY "Participants visibles par les membres de la conversation"
  ON public.conversation_participants FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.conversation_participants cp
      WHERE cp.conversation_id = public.conversation_participants.conversation_id
        AND cp.user_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS "Ajout de participants à une conversation" ON public.conversation_participants;
CREATE POLICY "Ajout de participants à une conversation"
  ON public.conversation_participants FOR INSERT
  TO authenticated
  WITH CHECK (true);

-- RLS Messages
DROP POLICY IF EXISTS "Messages visibles par les participants" ON public.messages;
CREATE POLICY "Messages visibles par les participants"
  ON public.messages FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.conversation_participants
      WHERE conversation_id = public.messages.conversation_id AND user_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS "Envoi de message réservé aux participants" ON public.messages;
CREATE POLICY "Envoi de message réservé aux participants"
  ON public.messages FOR INSERT
  TO authenticated
  WITH CHECK (
    auth.uid() = sender_id AND
    EXISTS (
      SELECT 1 FROM public.conversation_participants
      WHERE conversation_id = public.messages.conversation_id AND user_id = auth.uid()
    )
  );

-- RLS Notifications
DROP POLICY IF EXISTS "Un utilisateur ne voit que ses propres notifications" ON public.notifications;
CREATE POLICY "Un utilisateur ne voit que ses propres notifications"
  ON public.notifications FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Mise à jour de ses propres notifications" ON public.notifications;
CREATE POLICY "Mise à jour de ses propres notifications"
  ON public.notifications FOR UPDATE
  TO authenticated
  USING (auth.uid() = user_id);
