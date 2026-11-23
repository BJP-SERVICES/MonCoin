-- ============================================================
-- MOBI – MIGRATION 009 : CORRECTIFS RLS MESSAGERIE
-- ============================================================

-- 1. Politique UPDATE manquante pour conversation_participants
--    (nécessaire pour markConversationAsRead → update last_read_at)
DROP POLICY IF EXISTS "Mise à jour de sa participation" ON public.conversation_participants;
CREATE POLICY "Mise à jour de sa participation"
  ON public.conversation_participants FOR UPDATE
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- 2. Politique UPDATE manquante pour messages
--    (nécessaire pour marquer les messages comme lus → update is_read)
DROP POLICY IF EXISTS "Mise à jour des messages reçus" ON public.messages;
CREATE POLICY "Mise à jour des messages reçus"
  ON public.messages FOR UPDATE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.conversation_participants
      WHERE conversation_id = public.messages.conversation_id AND user_id = auth.uid()
    )
  );
