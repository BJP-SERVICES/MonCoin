import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../shared/models/comment.dart';
import '../../../../shared/models/post.dart';

/// Service gérant les likes, favoris, commentaires et partages sur MOBI.
class InteractionService {
  InteractionService._();
  static final InteractionService instance = InteractionService._();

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
  /// Récupère la liste des commentaires d'une publication avec leurs auteurs.
  Future<List<Comment>> getComments(String postId) async {
    final response = await _client
        .from('comments')
        .select('*, profiles(*)')
        .eq('post_id', postId)
        .order('created_at', ascending: true);

    final list = response as List<dynamic>;
    return list
        .map((c) => Comment.fromJson(Map<String, dynamic>.from(c as Map)))
        .toList();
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

    return Comment.fromJson(Map<String, dynamic>.from(response as Map));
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
