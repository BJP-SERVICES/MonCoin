import 'user_profile.dart';

enum ReportTargetType {
  post,
  comment,
  place,
  user;

  String get label {
    switch (this) {
      case ReportTargetType.post:
        return 'Publication';
      case ReportTargetType.comment:
        return 'Commentaire';
      case ReportTargetType.place:
        return 'Lieu';
      case ReportTargetType.user:
        return 'Utilisateur';
    }
  }

  static ReportTargetType fromCode(String code) {
    return ReportTargetType.values.firstWhere(
      (e) => e.name == code,
      orElse: () => ReportTargetType.post,
    );
  }
}

enum ReportReason {
  spam,
  inappropriate,
  scam,
  harassment,
  misinformation,
  other;

  String get label {
    switch (this) {
      case ReportReason.spam:
        return 'Spam ou publicité abusive';
      case ReportReason.inappropriate:
        return 'Contenu inapproprié ou explicite';
      case ReportReason.scam:
        return 'Arnaque ou escroquerie';
      case ReportReason.harassment:
        return 'Harcèlement ou propos haineux';
      case ReportReason.misinformation:
        return 'Fausse information / Lieu inexistant';
      case ReportReason.other:
        return 'Autre motif';
    }
  }

  static ReportReason fromCode(String code) {
    return ReportReason.values.firstWhere(
      (e) => e.name == code,
      orElse: () => ReportReason.other,
    );
  }
}

enum ReportStatus {
  pending,
  reviewed,
  resolved,
  dismissed;

  String get label {
    switch (this) {
      case ReportStatus.pending:
        return 'En attente';
      case ReportStatus.reviewed:
        return 'En cours d\'examen';
      case ReportStatus.resolved:
        return 'Résolu';
      case ReportStatus.dismissed:
        return 'Rejeté / Sans suite';
    }
  }

  static ReportStatus fromCode(String code) {
    return ReportStatus.values.firstWhere(
      (e) => e.name == code,
      orElse: () => ReportStatus.pending,
    );
  }
}

class ContentReport {
  final String id;
  final String reporterId;
  final ReportTargetType targetType;
  final String targetId;
  final ReportReason reason;
  final String? details;
  final ReportStatus status;
  final String? moderatorId;
  final String? moderatorNotes;
  final String actionTaken;
  final DateTime createdAt;
  final DateTime? resolvedAt;
  final UserProfile? reporterProfile;

  const ContentReport({
    required this.id,
    required this.reporterId,
    required this.targetType,
    required this.targetId,
    required this.reason,
    this.details,
    this.status = ReportStatus.pending,
    this.moderatorId,
    this.moderatorNotes,
    this.actionTaken = 'none',
    required this.createdAt,
    this.resolvedAt,
    this.reporterProfile,
  });

  factory ContentReport.fromJson(Map<String, dynamic> json) {
    return ContentReport(
      id: json['id'] as String,
      reporterId: json['reporter_id'] as String,
      targetType: ReportTargetType.fromCode(json['target_type'] as String? ?? 'post'),
      targetId: json['target_id'] as String,
      reason: ReportReason.fromCode(json['reason'] as String? ?? 'other'),
      details: json['details'] as String?,
      status: ReportStatus.fromCode(json['status'] as String? ?? 'pending'),
      moderatorId: json['moderator_id'] as String?,
      moderatorNotes: json['moderator_notes'] as String?,
      actionTaken: json['action_taken'] as String? ?? 'none',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
      resolvedAt: json['resolved_at'] != null
          ? DateTime.parse(json['resolved_at'] as String)
          : null,
      reporterProfile: json['profiles'] != null
          ? UserProfile.fromJson(Map<String, dynamic>.from(json['profiles'] as Map))
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'reporter_id': reporterId,
      'target_type': targetType.name,
      'target_id': targetId,
      'reason': reason.name,
      if (details != null) 'details': details,
      'status': status.name,
      if (moderatorId != null) 'moderator_id': moderatorId,
      if (moderatorNotes != null) 'moderator_notes': moderatorNotes,
      'action_taken': actionTaken,
      'created_at': createdAt.toIso8601String(),
      if (resolvedAt != null) 'resolved_at': resolvedAt!.toIso8601String(),
    };
  }

  ContentReport copyWith({
    String? id,
    String? reporterId,
    ReportTargetType? targetType,
    String? targetId,
    ReportReason? reason,
    String? details,
    ReportStatus? status,
    String? moderatorId,
    String? moderatorNotes,
    String? actionTaken,
    DateTime? createdAt,
    DateTime? resolvedAt,
    UserProfile? reporterProfile,
  }) {
    return ContentReport(
      id: id ?? this.id,
      reporterId: reporterId ?? this.reporterId,
      targetType: targetType ?? this.targetType,
      targetId: targetId ?? this.targetId,
      reason: reason ?? this.reason,
      details: details ?? this.details,
      status: status ?? this.status,
      moderatorId: moderatorId ?? this.moderatorId,
      moderatorNotes: moderatorNotes ?? this.moderatorNotes,
      actionTaken: actionTaken ?? this.actionTaken,
      createdAt: createdAt ?? this.createdAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      reporterProfile: reporterProfile ?? this.reporterProfile,
    );
  }
}
