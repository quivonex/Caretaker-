import 'package:flutter/material.dart';

import '../../models/administrators/administrator_model.dart';
import '../../models/assignments/assignment_model.dart';
import '../../models/care_requests/care_request_model.dart';
import '../../models/caretakers/caretaker_model.dart';
import '../../models/complaints/complaint_model.dart';
import '../../models/documents/document_model.dart';
import '../../models/payments/payment_model.dart';
import '../../models/response/dashboard_responses.dart';
import '../../models/services/service_model.dart';
import '../../models/subscriptions/subscription_models.dart';
import '../../services/app_services.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/app_bars/page_header.dart';
import '../../widgets/cards/admin_card.dart';
import '../../widgets/cards/bar_chart_card.dart';
import '../../widgets/cards/dashboard_blocks.dart';
import '../../widgets/cards/showcase_blocks.dart';
import '../../widgets/cards/simple_table.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/navigation/nav_item.dart';
import '../shared/context_ext.dart';

/// Backend lists used by the dashboard.
class _Overview {
  const _Overview({
    required this.requests,
    required this.caretakers,
    required this.assignments,
    required this.payments,
    required this.complaints,
    required this.subscriptions,
    required this.performance,
    required this.notifications,
    required this.admins,
    required this.services,
    required this.documents,
  });

  final List<CareRequestModel> requests;
  final List<CaretakerModel> caretakers;
  final List<AssignmentModel> assignments;
  final List<PaymentModel> payments;
  final List<ComplaintModel> complaints;
  final List<SubscriptionModel> subscriptions;
  final PerformanceDashboard performance;
  final NotificationDashboard notifications;
  final List<AdministratorModel> admins;
  final List<CareServiceModel> services;
  final List<DocumentModel> documents;
}

Future<_Overview> _loadOverview(AppServices services) async {
  final results = await Future.wait<dynamic>([
    services.careRequests.all(),
    services.caretakers.caretakers(),
    services.assignments.all(),
    services.payments.all(),
    services.complaints.all(),
    services.subscriptions.all(),
    services.performance.dashboard(),
    services.notifications.dashboard(),
    services.administrators.administrators(),
    services.catalog.services(),
    services.documents.all(),
  ]);
  return _Overview(
    requests: results[0] as List<CareRequestModel>,
    caretakers: results[1] as List<CaretakerModel>,
    assignments: results[2] as List<AssignmentModel>,
    payments: results[3] as List<PaymentModel>,
    complaints: results[4] as List<ComplaintModel>,
    subscriptions: results[5] as List<SubscriptionModel>,
    performance: results[6] as PerformanceDashboard,
    notifications: results[7] as NotificationDashboard,
    admins: results[8] as List<AdministratorModel>,
    services: results[9] as List<CareServiceModel>,
    documents: results[10] as List<DocumentModel>,
  );
}

double _amount(PaymentModel p) => double.tryParse(p.amount) ?? 0;

int _inWindow(Iterable<String> dates, int fromDaysAgo, int toDaysAgo) {
  final now = DateTime.now();
  final from = now.subtract(Duration(days: fromDaysAgo));
  final to = now.subtract(Duration(days: toDaysAgo));
  return dates.where((raw) {
    final d = DateTime.tryParse(raw)?.toLocal();
    return d != null && d.isAfter(from) && !d.isAfter(to);
  }).length;
}

double _paidIn(List<PaymentModel> paid, int fromDaysAgo, int toDaysAgo) {
  final now = DateTime.now();
  final from = now.subtract(Duration(days: fromDaysAgo));
  final to = now.subtract(Duration(days: toDaysAgo));
  return paid.where((p) {
    final d = DateTime.tryParse(p.createdAt)?.toLocal();
    return d != null && d.isAfter(from) && !d.isAfter(to);
  }).fold<double>(0, (s, p) => s + _amount(p));
}

String? _assignedTo(CareRequestModel r) {
  if (r.caretakers.isEmpty) return null;
  final ok = r.caretakers
      .where((c) => const {'ACCEPTED', 'COMPLETED'}.contains(c.status));
  return (ok.isNotEmpty ? ok.first : r.caretakers.first).name;
}

/// `1250000` -> `12.5L`, `4500` -> `4.5K`.
String _short(double value) {
  if (value >= 100000) return '${(value / 100000).toStringAsFixed(1)}L';
  if (value >= 1000) return '${(value / 1000).toStringAsFixed(1)}K';
  return value.toStringAsFixed(0);
}

const List<String> _monthNames = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// Total of the successful payments created in [month].
BarValue _monthBar(List<PaymentModel> payments, DateTime month) {
  var total = 0.0;
  for (final p in payments) {
    final date = DateTime.tryParse(p.createdAt)?.toLocal();
    if (p.status == 'SUCCESS' &&
        date != null &&
        date.year == month.year &&
        date.month == month.month) {
      total += _amount(p);
    }
  }
  return BarValue(_monthNames[month.month - 1], total, '₹${_short(total)}');
}

/// The last six months, oldest first.
List<BarValue> _monthlyPayments(List<PaymentModel> payments) {
  final now = DateTime.now();
  return [
    for (var back = 5; back >= 0; back--)
      _monthBar(payments, DateTime(now.year, now.month - back)),
  ];
}

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    final name = context.currentUser?.displayName ?? '';
    return AsyncView<_Overview>(
      load: () => _loadOverview(services),
      builder: (context, data, reload) => RefreshIndicator(
        onRefresh: reload,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: pagePadding(context),
          children: _content(context, data, name, () => reload()),
        ),
      ),
    );
  }

  Widget _link(BuildContext context, String path) => TextButton(
        onPressed: () => goTo(context, path),
        child: const Text('View all'),
      );

  static String _today() {
    const days = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday',
      'Sunday',
    ];
    final now = DateTime.now();
    return '${days[now.weekday - 1]}, ${now.day} ${_monthNames[now.month - 1]} ${now.year}';
  }

  List<Widget> _content(
      BuildContext context, _Overview data, String name, VoidCallback reload) {
    final t = Theme.of(context).textTheme;
    int countOf<T>(List<T> list, bool Function(T) test) =>
        list.where(test).length;

    final successful =
        data.payments.where((p) => p.status == 'SUCCESS').toList();
    successful.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final paid = successful.fold<double>(0, (sum, p) => sum + _amount(p));
    final pendingList =
        data.payments.where((p) => p.status == 'PENDING').toList();
    final awaiting = countOf(data.requests,
        (r) => r.status == 'PENDING' || r.status == 'REVIEWING');
    final pendingDocuments =
        countOf(data.documents, (d) => d.status == 'PENDING');
    final openComplaints = countOf(
        data.complaints,
        (c) =>
            c.status != 'RESOLVED' &&
            c.status != 'CLOSED' &&
            c.status != 'REJECTED');
    final activeCaretakers = countOf(data.caretakers, (c) => c.isActive);
    final assignedJobs =
        countOf(data.assignments, (a) => a.status == 'ACCEPTED');
    // ISO timestamps sort correctly as text.
    final requests = [...data.requests]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final accepted =
        data.assignments.where((a) => a.status == 'ACCEPTED').toList();
    final dutyIds = {
      for (final a in accepted)
        if (a.isActive && a.workStatus != 'COMPLETED') a.caretaker,
    };
    final onDuty = data.caretakers
        .where((c) => c.isActive && dutyIds.contains(c.user))
        .length;
    final available = activeCaretakers - onDuty;
    final inactive = data.caretakers.length - activeCaretakers;
    final activity = <ActivityItem>[
      for (final r in requests.take(6))
        ActivityItem(Icons.add_rounded, AppColors.info, 'New care request',
            'for ${r.patientName} - ${r.serviceName}', r.createdAt),
      for (final p in successful.take(6))
        ActivityItem(
            Icons.currency_rupee_rounded,
            AppColors.success,
            'Payment received ${rupees(_amount(p))}',
            p.customerEmail,
            p.verifiedAt ?? p.createdAt),
      for (final a in data.assignments.take(6))
        ActivityItem(
            Icons.assignment_ind_outlined,
            AppColors.primary,
            'Assignment created',
            'for ${a.caretakerName ?? a.caretakerEmail}',
            a.assignedAt),
      for (final c in data.complaints.take(6))
        ActivityItem(Icons.report_problem_outlined, AppColors.danger,
            'Complaint raised', c.subject, c.createdAt),
    ]..sort((a, b) => b.when.compareTo(a.when));

    Widget two(String title, String subtitle) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600)),
            Text(subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 11.5, color: AppColors.textMuted)),
          ],
        );

    Widget plain(String value) => Text(value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12.5));

    const empty = Padding(
      padding: EdgeInsets.all(28),
      child: Center(
        child: Text('No records yet',
            style: TextStyle(color: AppColors.textMuted)),
      ),
    );

    const gap = SizedBox(height: 22);

    return [
      // Greeting: plain text on the page, no banner.
      Padding(
        padding: const EdgeInsets.fromLTRB(2, 0, 2, 18),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_today(), style: t.bodySmall),
                  const SizedBox(height: 2),
                  Text(name.isEmpty ? 'Hello' : 'Hello, $name',
                      style: t.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                      awaiting + pendingDocuments + pendingList.length +
                                  openComplaints ==
                              0
                          ? 'Everything is up to date.'
                          : 'Here is what needs you today.',
                      style: t.bodyMedium
                          ?.copyWith(color: AppColors.textMuted)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Refresh'),
              onPressed: reload,
            ),
          ],
        ),
      ),
      TrendKpiGrid([
        TrendKpi(Icons.assignment_rounded, 'Total Requests',
            '${data.requests.length}',
            color: AppColors.primary,
            change: changeOf(_inWindow(data.requests.map((r) => r.createdAt), 30, 0),
                _inWindow(data.requests.map((r) => r.createdAt), 60, 30)),
            path: '/care-requests'),
        TrendKpi(Icons.groups_rounded, 'Active Caretakers', '$activeCaretakers',
            color: AppColors.info,
            change: changeOf(
                _inWindow(data.caretakers.map((c) => c.createdAt), 30, 0),
                _inWindow(data.caretakers.map((c) => c.createdAt), 60, 30)),
            path: '/caretakers'),
        TrendKpi(Icons.check_rounded, 'Assigned Jobs', '$assignedJobs',
            color: AppColors.success,
            change: changeOf(
                _inWindow(accepted.map((a) => a.assignedAt), 30, 0),
                _inWindow(accepted.map((a) => a.assignedAt), 60, 30)),
            path: '/assignments'),
        TrendKpi(Icons.currency_rupee_rounded, 'Revenue', rupees(paid),
            color: AppColors.accent,
            change: changeOf(_paidIn(successful, 30, 0), _paidIn(successful, 60, 30)),
            path: '/payments'),
      ]),
      gap,
      SplitRow(
        main: LineTrendCard(
          title: 'Care Requests Trend',
          dates: data.requests.map((r) => r.createdAt).toList(),
        ),
        side: DonutCard(
          title: 'Caretaker Availability',
          path: '/caretakers',
          parts: [
            DonutPart('Available', available, AppColors.primary),
            DonutPart('On Duty', onDuty, const Color(0xFF8FD3B6)),
            DonutPart('Inactive', inactive, AppColors.accent),
          ],
        ),
      ),
      gap,
      SplitRow(
        main: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ShowTitle('Recent Care Requests', path: '/care-requests'),
            RecentRequestsCard(
              path: '/care-requests',
              rows: [
                for (final r in requests.take(6))
                  RecentRow(
                    patient: r.patientName,
                    service: r.serviceName,
                    status: r.status,
                    assignedTo: _assignedTo(r),
                    date: Fmt.date(r.preferredDate),
                  ),
              ],
            ),
          ],
        ),
        side: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ShowTitle('Recent Activity', link: null),
            ActivityTimeline(activity.take(5).toList()),
          ],
        ),
      ),
      gap,
      SplitRow(
        main: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const BlockTitle('Money'),
            BarChartCard(
              title: 'Verified payments - last 6 months',
              bars: _monthlyPayments(data.payments),
            ),
          ],
        ),
        side: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const BlockTitle('Needs your attention'),
            AttentionPanel(
              title: 'Waiting for you',
              items: [
                Attention('Care requests to review', 'New or being reviewed',
                    awaiting, Icons.pending_actions_rounded, '/care-requests'),
                Attention('Documents to verify', 'Uploaded by caretakers',
                    pendingDocuments, Icons.description_outlined,
                    '/documents'),
                Attention('Payments to verify', 'Marked as pending',
                    pendingList.length, Icons.payments_outlined, '/payments'),
                Attention('Open complaints', 'Not yet resolved',
                    openComplaints, Icons.report_problem_outlined,
                    '/complaints',
                    color: AppColors.danger),
              ],
            ),
          ],
        ),
      ),
      gap,
      const BlockTitle('Caretaker admin teams'),
      Panel(
        title: 'Teams and accepted requests',
        trailing: _link(context, '/caretaker-admins'),
        padding: EdgeInsets.zero,
        child: data.admins.isEmpty
            ? empty
            : SimpleTable(
                headings: const [
                  'Caretaker admin',
                  'Team',
                  'Accepted',
                  'Open now',
                ],
                rows: [
                  for (final a in data.admins)
                    () {
                      final email = a.email.toLowerCase();
                      final team = data.caretakers
                          .where((c) =>
                              (c.createdByEmail ?? '').toLowerCase() == email)
                          .length;
                      final mine = data.requests
                          .where((r) =>
                              (r.handledByEmail ?? '').toLowerCase() == email)
                          .toList();
                      final openNow = mine
                          .where((r) => !const [
                                'COMPLETED',
                                'CANCELLED',
                                'REJECTED'
                              ].contains(r.status))
                          .length;
                      final name = '${a.firstName} ${a.lastName}'.trim();
                      return [
                        two(name.isEmpty ? a.email : name, a.email),
                        plain('$team caretakers'),
                        plain('${mine.length} requests'),
                        plain('$openNow'),
                      ];
                    }(),
                ],
              ),
      ),
    ];
  }
}
