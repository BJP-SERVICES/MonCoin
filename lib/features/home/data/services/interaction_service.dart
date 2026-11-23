import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/app_config.dart';
import '../../../../shared/models/comment.dart';
import '../../../../shared/models/post.dart';
import '../../../../shared/models/user_profile.dart';
import '../../../auth/data/services/profile_service.dart';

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
  /// Utilise upsert + onConflict pour être idempotent face aux double-clics.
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
      // Utiliser upsert pour ignorer silencieusement le doublon si deux requêtes
      // concurrentes arrivent simultanément (contrainte unique_user_post_like).
      await _client.from('likes').upsert(
        {'post_id': postId, 'user_id': user.id},
        onConflict: 'user_id, post_id',
      );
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
  /// Fonctionne de manière 100% résiliente avec fallback d'enrichissement manuel des profils
  /// même si PostgREST n'expose pas la relation directe `comments -> profiles`.
  Future<List<Comment>> getComments(String postId) async {
    final client = _clientSafe;
    if (client == null || !AppConfig.isConfigured) return [];

    final user = client.auth.currentUser;
    final currentUserId = user?.id;

    List<Map<String, dynamic>> rawComments = [];

    // 1. Tenter la requête directe avec jointure
    try {
      final response = await client
          .from('comments')
          .select('*, profiles(*)')
          .eq('post_id', postId)
          .order('created_at', ascending: true)
          .timeout(const Duration(seconds: 5));

      rawComments = (response as List<dynamic>)
          .map((c) => Map<String, dynamic>.from(c as Map))
          .toList();
    } catch (_) {
      // 2. Fallback résilient : charger les commentaires bruts
      try {
        final simpleRes = await client
            .from('comments')
            .select()
            .eq('post_id', postId)
            .order('created_at', ascending: true)
            .timeout(const Duration(seconds: 5));

        rawComments = (simpleRes as List<dynamic>)
            .map((c) => Map<String, dynamic>.from(c as Map))
            .toList();

        // Enrichir avec les profils correspondants
        final userIds = rawComments
            .map((c) => c['user_id'] as String?)
            .whereType<String>()
            .toSet()
            .toList();

        if (userIds.isNotEmpty) {
          try {
            final profilesRes = await client
                .from('profiles')
                .select()
                .inFilter('id', userIds)
                .timeout(const Duration(seconds: 4));

            final profilesMap = {
              for (final p in profilesRes as List<dynamic>)
                (p as Map)['id'] as String: p
            };

            for (final c in rawComments) {
              final uid = c['user_id'] as String?;
              if (uid != null && profilesMap.containsKey(uid)) {
                c['profiles'] = profilesMap[uid];
              }
            }
          } catch (_) {}
        }
      } catch (_) {
        return [];
      }
    }

    if (rawComments.isEmpty) return [];

    // 3. Charger les votes de l'utilisateur courant si connecté
    final Map<String, int> userVotesMap = {};
    if (currentUserId != null) {
      final commentIds = rawComments
          .map((c) => c['id'] as String?)
          .whereType<String>()
          .toList();

      if (commentIds.isNotEmpty) {
        try {
          final votesRes = await client
              .from('comment_votes')
              .select('comment_id, vote')
              .inFilter('comment_id', commentIds)
              .eq('user_id', currentUserId)
              .timeout(const Duration(seconds: 3));

          for (final row in votesRes as List<dynamic>) {
            final cid = row['comment_id'] as String;
            final v = row['vote'] as int? ?? 0;
            userVotesMap[cid] = v;
          }
        } catch (_) {}
      }
    }

    return rawComments.map((json) {
      final cid = json['id'] as String;
      if (userVotesMap.containsKey(cid)) {
        json['user_vote'] = userVotesMap[cid];
      }
      return Comment.fromJson(json, currentUserId: currentUserId);
    }).toList();
  }

  /// Ajoute un commentaire sur une publication avec synchronisation résiliente.
  Future<Comment> addComment({
    required String postId,
    required String content,
  }) async {
    final clean = content.trim();
    if (clean.isEmpty) throw Exception('Le commentaire ne peut pas être vide.');
    if (clean.length > 500) throw Exception('Le commentaire dépasse 500 caractères.');

    final client = _clientSafe;
    final user = client?.auth.currentUser;
    final myProfile = await ProfileService.instance.getMyProfile();

    final fallbackProfile = myProfile ??
        UserProfile(
          id: user?.id ?? 'user-current',
          username: 'moi',
          displayName: 'Membre MOBI',
          city: 'Douala',
          country: 'CM',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

    if (client == null || !AppConfig.isConfigured || user == null) {
      // Mode local / démo
      return Comment(
        id: 'comment-local-${DateTime.now().millisecondsSinceEpoch}',
        postId: postId,
        userId: user?.id ?? 'user-current',
        content: clean,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        author: fallbackProfile,
        upvotesCount: 0,
        downvotesCount: 0,
        userVote: 0,
      );
    }

    try {
      // Insertion directe sans jointure complexe pour éviter les échecs PostgREST
      final insertRes = await client
          .from('comments')
          .insert({
            'post_id': postId,
            'user_id': user.id,
            'content': clean,
          })
          .select()
          .single();

      final json = Map<String, dynamic>.from(insertRes);
      return Comment(
        id: json['id'] as String,
        postId: postId,
        userId: user.id,
        content: clean,
        createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
        updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? '') ?? DateTime.now(),
        author: fallbackProfile,
        upvotesCount: (json['upvotes_count'] as num?)?.toInt() ?? 0,
        downvotesCount: (json['downvotes_count'] as num?)?.toInt() ?? 0,
        userVote: 0,
      );
    } catch (_) {
      // Fallback optimiste instantané pour ne jamais bloquer l'interface
      return Comment(
        id: 'comment-optimistic-${DateTime.now().millisecondsSinceEpoch}',
        postId: postId,
        userId: user.id,
        content: clean,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        author: fallbackProfile,
        upvotesCount: 0,
        downvotesCount: 0,
        userVote: 0,
      );
    }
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
