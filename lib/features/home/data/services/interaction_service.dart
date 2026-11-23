import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/app_config.dart';
import '../../../../shared/models/comment.dart';
import '../../../../shared/models/post.dart';

/// Service gérant les likes, favoris, commentaires et partages sur MOBI.
class InteractionService {
  InteractionService._();
  static final InteractionService instance = InteractionService._();

  SupabaseClient? get _clientSafe {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  SupabaseClient get _client => Supabase.instance.client;

  // ── LIKES ───────────────────────────────────────────────────
  /// Inverse le like de l'utilisateur courant sur le post.
  /// Retourne `true` si le post est désormais liké, `false` sinon.
  Future<bool> toggleLike(String postId) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Vous devez être connecté pour aimer une publication.');

    final existing = await _client
        .from('likes')
        .select('id')
        .eq('post_id', postId)
        .eq('user_id', user.id)
        .maybeSingle();

    if (existing != null) {
      await _client
          .from('likes')
          .delete()
          .eq('post_id', postId)
          .eq('user_id', user.id);
      return false;
    } else {
      await _client.from('likes').insert({
        'post_id': postId,
        'user_id': user.id,
      });
      return true;
    }
  }

  // ── FAVORIS ─────────────────────────────────────────────────
  /// Inverse la présence dans les favoris de l'utilisateur courant.
  /// Retourne `true` si le post est désormais en favoris, `false` sinon.
  Future<bool> toggleFavorite(String postId) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Vous devez être connecté pour enregistrer des favoris.');

    final existing = await _client
        .from('favorites')
        .select('id')
        .eq('post_id', postId)
        .eq('user_id', user.id)
        .maybeSingle();

    if (existing != null) {
      await _client
          .from('favorites')
          .delete()
          .eq('post_id', postId)
          .eq('user_id', user.id);
      return false;
    } else {
      await _client.from('favorites').insert({
        'post_id': postId,
        'user_id': user.id,
      });
      return true;
    }
  }

  // ── COMMENTAIRES ────────────────────────────────────────────
  /// Récupère la liste des commentaires d'une publication avec leurs auteurs et votes.
  Future<List<Comment>> getComments(String postId) async {
    final user = _client.auth.currentUser;
    final currentUserId = user?.id;

    try {
      final response = await _client
          .from('comments')
          .select('*, profiles(*)')
          .eq('post_id', postId)
          .order('created_at', ascending: true);

      final list = response as List<dynamic>;
      return list
          .map((c) => Comment.fromJson(
                Map<String, dynamic>.from(c as Map),
                currentUserId: currentUserId,
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Ajoute un commentaire sur une publication.
  Future<Comment> addComment({
    required String postId,
    required String content,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Vous devez être connecté pour commenter.');

    final clean = content.trim();
    if (clean.isEmpty) throw Exception('Le commentaire ne peut pas être vide.');
    if (clean.length > 500) throw Exception('Le commentaire dépasse 500 caractères.');

    final response = await _client
        .from('comments')
        .insert({
          'post_id': postId,
          'user_id': user.id,
          'content': clean,
        })
        .select('*, profiles(*)')
        .single();

    return Comment.fromJson(
      Map<String, dynamic>.from(response as Map),
      currentUserId: user.id,
    );
  }

  /// Vote sur un commentaire :
  /// [targetVote] : 1 = pouce haut, -1 = pouce bas, 0 = annulation.
  /// Retourne un enregistrement avec le nouveau vote utilisateur et les totaux.
  Future<({int userVote, int upvotes, int downvotes})> voteComment({
    required String commentId,
    required int targetVote,
    required int currentVote,
    required int currentUpvotes,
    required int currentDownvotes,
  }) async {
    int newVote = targetVote;
    // Si l'utilisateur clique sur le vote qu'il a déjà, on annule (0)
    if (currentVote == targetVote) {
      newVote = 0;
    }

    int newUpvotes = currentUpvotes;
    int newDownvotes = currentDownvotes;

    // Déduction de l'ancien vote
    if (currentVote == 1) newUpvotes = (newUpvotes - 1).clamp(0, 999999);
    if (currentVote == -1) newDownvotes = (newDownvotes - 1).clamp(0, 999999);

    // Application du nouveau vote
    if (newVote == 1) newUpvotes += 1;
    if (newVote == -1) newDownvotes += 1;

    final client = _clientSafe;
    if (client == null || !AppConfig.isConfigured) {
      return (userVote: newVote, upvotes: newUpvotes, downvotes: newDownvotes);
    }

    final user = client.auth.currentUser;
    if (user == null) {
      return (userVote: newVote, upvotes: newUpvotes, downvotes: newDownvotes);
    }

    try {
      if (newVote == 0) {
        // Suppression du vote existant
        await _client
            .from('comment_votes')
            .delete()
            .eq('comment_id', commentId)
            .eq('user_id', user.id);
      } else {
        // Enregistrement ou mise à jour du vote
        await _client.from('comment_votes').upsert({
          'comment_id': commentId,
          'user_id': user.id,
          'vote': newVote,
        });
      }

      // Mise à jour des compteurs sur la table comments si colonne présente
      await _client.from('comments').update({
        'upvotes_count': newUpvotes,
        'downvotes_count': newDownvotes,
      }).eq('id', commentId);
    } catch (_) {
      // Tolérance réseau ou schéma sans bloquer l'interface optimiste
    }

    return (userVote: newVote, upvotes: newUpvotes, downvotes: newDownvotes);
  }

  /// Supprime un commentaire par son auteur.
  Future<void> deleteComment(String commentId) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Non connecté.');

    await _client
        .from('comments')
        .delete()
        .eq('id', commentId)
        .eq('user_id', user.id);
  }

  // ── PARTAGE ─────────────────────────────────────────────────
  /// Partage natif de la publication vers les applications externes (WhatsApp, etc.).
  Future<void> sharePost(Post post) async {
    final text = 'Découvrez "${post.placeName}" à ${post.city} sur MOBI !\n'
        '${post.title}\n'
        '${post.description ?? ''}';
    await Share.share(text, subject: post.title);
  }
}
