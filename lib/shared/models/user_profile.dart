/// Modèle UserProfile — représente un profil public MOBI.
/// Correspond à la table public.profiles dans Supabase.
class UserProfile {
  final String id;
  final String username;
  final String displayName;
  final String? bio;
  final String? avatarUrl;
  final String city;
  final String country;
  final String? website;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isActive;
  final bool isVerified;
  final String role;

  // Compteurs (calculés à partir des données réelles de publications et abonnements)
  final int postsCount;
  final int followersCount;
  final int followingCount;

  const UserProfile({
    required this.id,
    required this.username,
    required this.displayName,
    this.bio,
    this.avatarUrl,
    this.city = '',
    this.country = 'CM',
    this.website,
    required this.createdAt,
    required this.updatedAt,
    this.isActive = true,
    this.isVerified = false,
    this.role = 'member',
    this.postsCount = 0,
    this.followersCount = 0,
    this.followingCount = 0,
  });

  /// Crée un UserProfile depuis la réponse JSON de Supabase.
  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id:            json['id'] as String,
      username:      json['username'] as String,
      displayName:   json['display_name'] as String,
      bio:           json['bio'] as String?,
      avatarUrl:     json['avatar_url'] as String?,
      city:          json['city'] as String? ?? '',
      country:       json['country'] as String? ?? 'CM',
      website:       json['website'] as String?,
      createdAt:     json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
      updatedAt:     json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : DateTime.now(),
      isActive:      json['is_active'] as bool? ?? true,
      isVerified:    json['is_verified'] as bool? ?? false,
      role:          json['role'] as String? ?? 'member',
      postsCount:    json['posts_count'] as int? ?? 0,
      followersCount: json['followers_count'] as int? ?? 0,
      followingCount: json['following_count'] as int? ?? 0,
    );
  }

  /// Sérialisation complète pour le cache local.
  Map<String, dynamic> toJson() {
    return {
      'id':             id,
      'username':       username,
      'display_name':   displayName,
      if (bio != null) 'bio': bio,
      if (avatarUrl != null) 'avatar_url': avatarUrl,
      'city':           city,
      'country':        country,
      if (website != null) 'website': website,
      'created_at':     createdAt.toIso8601String(),
      'updated_at':     updatedAt.toIso8601String(),
      'is_active':      isActive,
      'is_verified':    isVerified,
      'role':           role,
      'posts_count':    postsCount,
      'followers_count': followersCount,
      'following_count': followingCount,
    };
  }

  /// Convertit en Map pour Supabase (uniquement les champs modifiables).
  Map<String, dynamic> toUpdateJson() {
    return {
      'username':     username,
      'display_name': displayName,
      if (bio != null) 'bio': bio,
      if (avatarUrl != null) 'avatar_url': avatarUrl,
      'city':         city,
      if (website != null) 'website': website,
      'updated_at':   DateTime.now().toIso8601String(),
    };
  }

  /// Copie avec modification de certains champs.
  UserProfile copyWith({
    String? username,
    String? displayName,
    String? bio,
    String? avatarUrl,
    String? city,
    String? country,
    String? website,
    bool? isActive,
    bool? isVerified,
    String? role,
    int? postsCount,
    int? followersCount,
    int? followingCount,
  }) {
    return UserProfile(
      id:             id,
      username:       username ?? this.username,
      displayName:    displayName ?? this.displayName,
      bio:            bio ?? this.bio,
      avatarUrl:      avatarUrl ?? this.avatarUrl,
      city:           city ?? this.city,
      country:        country ?? this.country,
      website:        website ?? this.website,
      createdAt:      createdAt,
      updatedAt:      DateTime.now(),
      isActive:       isActive ?? this.isActive,
      isVerified:     isVerified ?? this.isVerified,
      role:           role ?? this.role,
      postsCount:     postsCount ?? this.postsCount,
      followersCount: followersCount ?? this.followersCount,
      followingCount: followingCount ?? this.followingCount,
    );
  }

  /// Vérifie si le profil est complet (username non temporaire généré par le trigger).
  bool get isSetupComplete {
    final isTemporaryUsername = RegExp(r'^mobi_[0-9a-fA-F]{8}$').hasMatch(username);
    return !isTemporaryUsername &&
        displayName.isNotEmpty &&
        username.length >= 3;
  }

  bool get isModerator => role == 'moderator' || role == 'super_admin';
  bool get isSuperAdmin => role == 'super_admin';

  @override
  String toString() => 'UserProfile(id: $id, username: @$username)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserProfile &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
