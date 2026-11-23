class AdminStats {
  final int usersCount;
  final int postsCount;
  final int placesCount;
  final int pendingReportsCount;

  const AdminStats({
    this.usersCount = 0,
    this.postsCount = 0,
    this.placesCount = 0,
    this.pendingReportsCount = 0,
  });

  factory AdminStats.fromJson(Map<String, dynamic> json) {
    return AdminStats(
      usersCount: json['users_count'] as int? ?? 0,
      postsCount: json['posts_count'] as int? ?? 0,
      placesCount: json['places_count'] as int? ?? 0,
      pendingReportsCount: json['pending_reports_count'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'users_count': usersCount,
      'posts_count': postsCount,
      'places_count': placesCount,
      'pending_reports_count': pendingReportsCount,
    };
  }
}
