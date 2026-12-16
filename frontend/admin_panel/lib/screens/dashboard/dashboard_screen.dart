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
import '../../widgets/cards/simple_table.dart';
import '../../widgets/cards/stat_card.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/status_chip.dart';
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
    final paid = successful.fold<double>(0, (sum, p) => sum + _amount(p));
    final pendingList =
        data.payments.where((p) => p.status == 'PENDING').toList();
    final pendingAmount =
        pendingList.fold<double>(0, (sum, p) => sum + _amount(p));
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
    final activeAdmins = countOf(data.admins, (a) => a.isActive);
    final activePlans =
        countOf(data.subscriptions, (s) => s.status == 'ACTIVE');
    int stage(String status) =>
        countOf(data.requests, (r) => r.status == status);
    final completed = stage('COMPLETED');
    final closed = completed + stage('CANCELLED') + stage('REJECTED');
    final open = data.requests.length - closed;
    final assignedJobs =
        countOf(data.assignments, (a) => a.status == 'ACCEPTED');
    // ISO timestamps sort correctly as text.
    final requests = [...data.requests]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final payments = [...data.payments]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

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
      KpiStrip([
        Stat('Open care requests', '$open', Icons.assignment_outlined,
            path: '/care-requests',
            caption: '${data.requests.length} in total'),
        Stat('Active caretakers', '$activeCaretakers',
            Icons.medical_services_outlined,
            path: '/caretakers',
            caption: '${data.caretakers.length} registered'),
        Stat('Collected', '₹ ${_short(paid)}', Icons.payments_outlined,
            color: AppColors.success,
            path: '/payments',
            caption: '${successful.length} payments'),
        Stat('Active plans', '$activePlans', Icons.card_membership_outlined,
            color: AppColors.accentDark,
            path: '/subscriptions',
            caption: '${data.subscriptions.length} subscriptions'),
      ]),
      gap,
      SplitRow(
        main: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const BlockTitle('Care requests by stage'),
            PipelineCard(
              title: 'From request to completed care',
              path: '/care-requests',
              stages: [
                Stage('New', stage('PENDING') + stage('REVIEWING'),
                    Icons.fiber_new_outlined),
                Stage('Approved', stage('APPROVED'),
                    Icons.thumb_up_alt_outlined),
                Stage('Assigned', stage('ASSIGNED'), Icons.badge_outlined),
                Stage('In care', stage('IN_PROGRESS'),
                    Icons.favorite_border_rounded),
                Stage('Done', completed, Icons.task_alt_rounded),
              ],
              progress: data.requests.isEmpty
                  ? 0
                  : completed / data.requests.length,
              footer: data.requests.isEmpty
                  ? 'No care requests yet'
                  : '$completed of ${data.requests.length} requests completed'
                      ' - ${stage('CANCELLED') + stage('REJECTED')} cancelled'
                      ' or rejected',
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
      const BlockTitle('Money'),
      SplitRow(
        main: BarChartCard(
          title: 'Verified payments - last 6 months',
          bars: _monthlyPayments(data.payments),
        ),
        side: MoneyPanel(
          title: 'Payments',
          path: '/payments',
          doneLabel: 'Collected',
          done: '₹ ${paid.toStringAsFixed(0)}',
          waitingLabel: 'Pending',
          waiting: '₹ ${pendingAmount.toStringAsFixed(0)}',
          share: paid + pendingAmount == 0
              ? 0
              : paid / (paid + pendingAmount),
          caption:
              '${successful.length} verified - ${pendingList.length} waiting to verify',
        ),
      ),
      gap,
      const BlockTitle('Team and services'),
      ResponsiveGrid(
        minWidth: 240,
        children: [
          MeterCard(
            icon: Icons.medical_services_outlined,
            title: 'Caretakers',
            value: '$activeCaretakers of ${data.caretakers.length} active',
            caption: '$assignedJobs on an accepted job',
            share: data.caretakers.isEmpty
                ? 0
                : activeCaretakers / data.caretakers.length,
            path: '/caretakers',
          ),
          MeterCard(
            icon: Icons.admin_panel_settings_outlined,
            title: 'Caretaker admins',
            value: '$activeAdmins of ${data.admins.length} active',
            caption: 'Manage teams and requests',
            share: data.admins.isEmpty ? 0 : activeAdmins / data.admins.length,
            path: '/caretaker-admins',
          ),
          MeterCard(
            icon: Icons.insights_outlined,
            title: 'Average performance',
            value: double.tryParse(data.performance.averageScore ?? '')
                    ?.toStringAsFixed(1) ??
                '-',
            caption: '${data.performance.totalReports} reports'
                ' - ${data.services.length} services offered',
            share: (double.tryParse(data.performance.averageScore ?? '') ??
                    0) /
                100,
            path: '/performance',
          ),
          MeterCard(
            icon: Icons.mark_email_unread_outlined,
            title: 'Notifications',
            value: '${data.notifications.unread} unread',
            caption: 'Across all users',
            share: 0,
            path: '/notifications',
          ),
        ],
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
      gap,
      const BlockTitle('Latest activity'),
      SplitRow(
        main: Panel(
          title: 'Recent care requests',
          trailing: _link(context, '/care-requests'),
          padding: EdgeInsets.zero,
          child: requests.isEmpty
              ? empty
              : SimpleTable(
                  headings: const ['Patient', 'Preferred date', 'Status'],
                  rows: [
                    for (final r in requests.take(6))
                      [
                        two(r.patientName, r.serviceName),
                        plain(Fmt.text(Fmt.date(r.preferredDate))),
                        StatusChip(r.status),
                      ],
                  ],
                ),
        ),
        side: Panel(
          title: 'Recent payments',
          trailing: _link(context, '/payments'),
          padding: EdgeInsets.zero,
          child: payments.isEmpty
              ? empty
              : SimpleTable(
                  headings: const ['Customer', 'Status'],
                  rows: [
                    for (final p in payments.take(6))
                      [
                        two(Fmt.money(p.amount) ?? '-', p.customerEmail),
                        StatusChip(p.status),
                      ],
                  ],
                ),
        ),
      ),
    ];
  }
}
