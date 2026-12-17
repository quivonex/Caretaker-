import '../../utils/json.dart';

/// `data` of `/performance/dashboard/`.
class PerformanceDashboard {
  const PerformanceDashboard({
    required this.totalReports,
    required this.averageScore,
    required this.excellentCount,
    required this.goodCount,
    required this.averageCount,
    required this.poorCount,
  });

  final int totalReports;
  final String? averageScore;
  final int excellentCount;
  final int goodCount;
  final int averageCount;
  final int poorCount;

  factory PerformanceDashboard.fromJson(Json j) => PerformanceDashboard(
        totalReports: asInt(j['total_reports']),
        averageScore: asStringOrNull(j['average_score']),
        excellentCount: asInt(j['excellent_count']),
        goodCount: asInt(j['good_count']),
        averageCount: asInt(j['average_count']),
        poorCount: asInt(j['poor_count']),
      );
}

/// `/ratings/caretaker-summary/` (fields are at the top level).
class CaretakerRatingSummary {
  const CaretakerRatingSummary({
    required this.caretakerId,
    required this.caretakerEmail,
    required this.averageRating,
    required this.totalRatings,
  });

  final int caretakerId;
  final String caretakerEmail;
  final String averageRating;
  final int totalRatings;

  factory CaretakerRatingSummary.fromJson(Json j) => CaretakerRatingSummary(
        caretakerId: asInt(j['caretaker_id']),
        caretakerEmail: asString(j['caretaker_email']),
        averageRating: asString(j['average_rating'], '0'),
        totalRatings: asInt(j['total_ratings']),
      );
}

/// `/notifications/dashboard/` (fields are at the top level).
class NotificationDashboard {
  const NotificationDashboard({
    required this.total,
    required this.read,
    required this.unread,
    required this.byType,
  });

  final int total;
  final int read;
  final int unread;
  final Map<String, int> byType;

  factory NotificationDashboard.fromJson(Json j) => NotificationDashboard(
        total: asInt(j['total_notifications']),
        read: asInt(j['read_count']),
        unread: asInt(j['unread_count']),
        byType: asCountMap(j['by_type']),
      );
}

/// `data` of `/reports/dashboard/`.
class ReportDashboard {
  const ReportDashboard({required this.totalReports, required this.myReports, required this.byType});

  final int totalReports;
  final int myReports;
  final Map<String, int> byType;

  factory ReportDashboard.fromJson(Json j) => ReportDashboard(
        totalReports: asInt(j['total_reports']),
        myReports: asInt(j['my_reports']),
        byType: asCountMap(j['report_type_wise_count']),
      );
}

/// `data` of `/audit-logs/dashboard/`.
class AuditDashboard {
  const AuditDashboard({
    required this.totalLogs,
    required this.todayLogs,
    required this.byAction,
    required this.byModule,
  });

  final int totalLogs;
  final int todayLogs;
  final Map<String, int> byAction;
  final Map<String, int> byModule;

  factory AuditDashboard.fromJson(Json j) => AuditDashboard(
        totalLogs: asInt(j['total_logs']),
        todayLogs: asInt(j['today_logs']),
        byAction: asCountMap(j['action_wise_count']),
        byModule: asCountMap(j['module_wise_count']),
      );
}

/// `data` of `/ai-assistant/dashboard/`.
class AiDashboard {
  const AiDashboard({
    required this.totalSessions,
    required this.activeSessions,
    required this.closedSessions,
    required this.totalMessages,
  });

  final int totalSessions;
  final int activeSessions;
  final int closedSessions;
  final int totalMessages;

  factory AiDashboard.fromJson(Json j) => AiDashboard(
        totalSessions: asInt(j['total_sessions']),
        activeSessions: asInt(j['active_sessions']),
        closedSessions: asInt(j['closed_sessions']),
        totalMessages: asInt(j['total_messages']),
      );
}
