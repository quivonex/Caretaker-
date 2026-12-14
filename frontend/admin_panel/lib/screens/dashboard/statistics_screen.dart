import 'package:flutter/material.dart';

import '../../models/response/dashboard_responses.dart';
import '../../services/app_services.dart';
import '../../widgets/cards/dashboard_view.dart';
import '../../widgets/cards/stat_card.dart';
import '../shared/context_ext.dart';

/// System statistics from the backend dashboard endpoints.
class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});

  Future<DashboardData> _load(AppServices s) async {
    final results = await Future.wait<dynamic>([
      s.reports.dashboard(),
      s.auditLogs.dashboard(),
      s.ai.dashboard(),
      s.notifications.dashboard(),
      s.performance.dashboard(),
    ]);
    final reports = results[0] as ReportDashboard;
    final audit = results[1] as AuditDashboard;
    final ai = results[2] as AiDashboard;
    final notifications = results[3] as NotificationDashboard;
    final performance = results[4] as PerformanceDashboard;
    return DashboardData(
      stats: [
        Stat('Reports', '${reports.totalReports}', Icons.bar_chart,
            path: '/reports'),
        Stat('My reports', '${reports.myReports}', Icons.folder_outlined,
            path: '/reports'),
        Stat('Audit entries', '${audit.totalLogs}', Icons.history,
            path: '/audit-logs'),
        Stat('Audit entries today', '${audit.todayLogs}', Icons.today,
            path: '/audit-logs'),
        Stat('Chat sessions', '${ai.totalSessions}', Icons.forum_outlined),
        Stat('Active chats', '${ai.activeSessions}', Icons.chat_outlined),
        Stat('Chat messages', '${ai.totalMessages}', Icons.sms_outlined),
        Stat('Notifications', '${notifications.total}',
            Icons.notifications_outlined),
        Stat('Performance reports', '${performance.totalReports}',
            Icons.insights_outlined,
            path: '/performance'),
        Stat('Average performance', performance.averageScore ?? '-',
            Icons.speed_outlined,
            path: '/performance'),
      ],
      breakdowns: [
        BreakdownCard(title: 'Reports by type', counts: reports.byType),
        BreakdownCard(title: 'Audit by action', counts: audit.byAction),
        BreakdownCard(title: 'Audit by module', counts: audit.byModule),
        BreakdownCard(
            title: 'Notifications by type', counts: notifications.byType),
        BreakdownCard(title: 'Performance', counts: {
          'EXCELLENT': performance.excellentCount,
          'GOOD': performance.goodCount,
          'AVERAGE': performance.averageCount,
          'POOR': performance.poorCount,
        }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    return DashboardView(load: () => _load(services));
  }
}
