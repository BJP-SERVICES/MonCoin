-- ============================================================
-- MonCoin – MIGRATION 013 : CORRECTIF RLS & RPC MESSAGERIE
-- Corrige la récursion infinie (42P17) sur conversation_participants
-- et ajoute la fonction atomique get_or_create_conversation.
-- ============================================================

-- 1. Fonction helper SECURITY DEFINER pour vérifier l'appartenance
--    à une conversation sans déclencher de récursion RLS.
CREATE OR REPLACE FUNCTION public.is_conversation_member(p_conv_id UUID, p_user_id UUID)
RETURNS BOOLEAN
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.conversation_participants
    WHERE conversation_id = p_conv_id
      AND user_id = p_user_id
  );
$$;

GRANT EXECUTE ON FUNCTION public.is_conversation_member(UUID, UUID) TO authenticated;

-- 2. Corriger la politique SELECT récursive sur conversation_participants
DROP POLICY IF EXISTS "Participants visibles par les membres de la conversation" ON public.conversation_participants;
CREATE POLICY "Participants visibles par les membres de la conversation"
  ON public.conversation_participants FOR SELECT
  TO authenticated
  USING (
    user_id = auth.uid()
    OR public.is_conversation_member(conversation_id, auth.uid())
  );

-- 3. Mettre à jour les politiques conversations & messages pour utiliser le helper
DROP POLICY IF EXISTS "Un membre voit ses propres conversations" ON public.conversations;
CREATE POLICY "Un membre voit ses propres conversations"
  ON public.conversations FOR SELECT
  TO authenticated
  USING (public.is_conversation_member(id, auth.uid()));

DROP POLICY IF EXISTS "Messages visibles par les participants" ON public.messages;
CREATE POLICY "Messages visibles par les participants"
  ON public.messages FOR SELECT
  TO authenticated
  USING (public.is_conversation_member(conversation_id, auth.uid()));

DROP POLICY IF EXISTS "Envoi de message réservé aux participants" ON public.messages;
CREATE POLICY "Envoi de message réservé aux participants"
  ON public.messages FOR INSERT
  TO authenticated
  WITH CHECK (
    auth.uid() = sender_id
    AND public.is_conversation_member(conversation_id, auth.uid())
  );

DROP POLICY IF EXISTS "Mise à jour des messages reçus" ON public.messages;
CREATE POLICY "Mise à jour des messages reçus"
  ON public.messages FOR UPDATE
  TO authenticated
  USING (public.is_conversation_member(conversation_id, auth.uid()));

-- 4. Fonction RPC atomique pour récupérer ou créer une conversation 1-à-1
CREATE OR REPLACE FUNCTION public.get_or_create_conversation(p_other_user_id UUID)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_me UUID := auth.uid();
  v_conv_id UUID;
BEGIN
  IF v_me IS NULL THEN
    RAISE EXCEPTION 'Authentification requise.';
  END IF;

  IF p_other_user_id IS NULL OR p_other_user_id = v_me THEN
    RAISE EXCEPTION 'Destinataire invalide.';
  END IF;

  -- Chercher une conversation existante entre les deux utilisateurs
  SELECT cp1.conversation_id INTO v_conv_id
  FROM public.conversation_participants cp1
  JOIN public.conversation_participants cp2
    ON cp1.conversation_id = cp2.conversation_id
  WHERE cp1.user_id = v_me
    AND cp2.user_id = p_other_user_id
  LIMIT 1;

  IF v_conv_id IS NOT NULL THEN
    RETURN v_conv_id;
  END IF;

  -- Créer une nouvelle conversation et ajouter les 2 participants
  INSERT INTO public.conversations DEFAULT VALUES
  RETURNING id INTO v_conv_id;

  INSERT INTO public.conversation_participants (conversation_id, user_id)
  VALUES
    (v_conv_id, v_me),
    (v_conv_id, p_other_user_id);

  RETURN v_conv_id;
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_or_create_conversation(UUID) TO authenticated;
