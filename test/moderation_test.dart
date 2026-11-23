import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobi/features/moderation/data/services/admin_service.dart';
import 'package:mobi/features/moderation/presentation/screens/admin_dashboard_screen.dart';
import 'package:mobi/features/moderation/presentation/widgets/report_dialog.dart';
import 'package:mobi/shared/models/admin_stats.dart';
import 'package:mobi/shared/models/content_report.dart';

void main() {
  group('ContentReport Model', () {
    final now = DateTime.now();

    test('ContentReport désérialisation JSON complète', () {
      final json = {
        'id': 'rep-1',
        'reporter_id': 'user-1',
        'target_type': 'post',
        'target_id': 'post-1',
        'reason': 'scam',
        'details': 'Fausses réductions sur le menu.',
        'status': 'pending',
        'action_taken': 'none',
        'created_at': now.toIso8601String(),
        'profiles': {
          'id': 'user-1',
          'username': 'paul_douala',
          'display_name': 'Paul D.',
        },
      };

      final report = ContentReport.fromJson(json);
      expect(report.id, 'rep-1');
      expect(report.targetType, ReportTargetType.post);
      expect(report.reason, ReportReason.scam);
      expect(report.status, ReportStatus.pending);
      expect(report.details, contains('Fausses réductions'));
      expect(report.reporterProfile?.username, 'paul_douala');
    });

    test('ReportEnums labels et fromCode', () {
      expect(ReportTargetType.post.label, 'Publication');
      expect(ReportTargetType.comment.label, 'Commentaire');
      expect(ReportTargetType.user.label, 'Utilisateur');

      expect(ReportReason.spam.label, contains('Spam'));
      expect(ReportReason.inappropriate.label, contains('inapproprié'));
      expect(ReportReason.fromCode('spam'), ReportReason.spam);

      expect(ReportStatus.pending.label, 'En attente');
      expect(ReportStatus.resolved.label, 'Résolu');
      expect(ReportStatus.fromCode('resolved'), ReportStatus.resolved);
    });

    test('ContentReport toJson sérialisation', () {
      final report = ContentReport(
        id: 'rep-2',
        reporterId: 'user-2',
        targetType: ReportTargetType.user,
        targetId: 'user-spammer',
        reason: ReportReason.spam,
        status: ReportStatus.reviewed,
        createdAt: now,
      );

      final json = report.toJson();
      expect(json['id'], 'rep-2');
      expect(json['target_type'], 'user');
      expect(json['reason'], 'spam');
      expect(json['status'], 'reviewed');
    });
  });

  group('AdminStats Model', () {
    test('AdminStats désérialisation et toJson', () {
      final json = {
        'users_count': 150,
        'posts_count': 320,
        'places_count': 50,
        'pending_reports_count': 5,
      };

      final stats = AdminStats.fromJson(json);
      expect(stats.usersCount, 150);
      expect(stats.postsCount, 320);
      expect(stats.placesCount, 50);
      expect(stats.pendingReportsCount, 5);

      final out = stats.toJson();
      expect(out['pending_reports_count'], 5);
    });
  });

  group('AdminService (Mode démo)', () {
    final service = AdminService.instance;

    test('getAdminStats renvoie les métriques par défaut', () async {
      final stats = await service.getAdminStats();
      expect(stats.usersCount, greaterThan(0));
      expect(stats.placesCount, greaterThan(0));
    });

    test('getReports renvoie la liste des signalements de test', () async {
      final reports = await service.getReports();
      expect(reports, isNotEmpty);
      expect(reports.first.reason, isNotNull);
    });

    test('getAllUsers renvoie la liste des membres', () async {
      final users = await service.getAllUsers();
      expect(users, isNotEmpty);
      expect(users.any((u) => u.isModerator), isTrue);
    });
  });

  group('UI Widgets Phase 8', () {
    testWidgets('ReportDialog affiche le motif et le bouton Signaler', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: ReportDialog(
                targetType: ReportTargetType.post,
                targetId: 'p-1',
                targetTitle: 'Super Plage Kribi',
              ),
            ),
          ),
        ),
      );

      expect(find.text('Signaler publication'), findsOneWidget);
      expect(find.text('Super Plage Kribi'), findsOneWidget);
      expect(find.text('Sélectionnez un motif :'), findsOneWidget);
      expect(find.text('Signaler'), findsOneWidget);
    });

    testWidgets('AdminDashboardScreen affiche les 4 onglets', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: AdminDashboardScreen(),
          ),
        ),
      );

      // Titre AppBar
      expect(find.text('Modération & Admin'), findsOneWidget);

      // Les 4 onglets
      expect(find.text('Vue d\'ensemble'), findsOneWidget);
      expect(find.text('Signalements'), findsOneWidget);
      expect(find.text('Publications'), findsOneWidget);
      expect(find.text('Membres'), findsOneWidget);
    });
  });
}
