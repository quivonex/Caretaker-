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

  List<Widget> _content(
      BuildContext context, _Overview data, String name, VoidCallback reload) {
    final successful =
        data.payments.where((p) => p.status == 'SUCCESS').toList();
    final paid = successful.fold<double>(0, (sum, p) => sum + _amount(p));
    final awaiting = data.requests
        .where((r) => r.status == 'PENDING' || r.status == 'REVIEWING')
        .length;
    final pendingDocuments =
        data.documents.where((d) => d.status == 'PENDING').length;
    final pendingPayments =
        data.payments.where((p) => p.status == 'PENDING').length;
    final openComplaints = data.complaints
        .where((c) =>
            c.status != 'RESOLVED' &&
            c.status != 'CLOSED' &&
            c.status != 'REJECTED')
        .length;
    // ISO timestamps sort correctly as text.
    final requests = [...data.requests]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final payments = [...data.payments]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final kpis = <Stat>[
      Stat('Care requests', '${data.requests.length}',
          Icons.assignment_outlined,
          path: '/care-requests', caption: '$awaiting awaiting review'),
      Stat('Caretakers', '${data.caretakers.length}',
          Icons.medical_services_outlined,
          color: AppColors.info,
          path: '/caretakers',
          caption:
              '${data.caretakers.where((c) => c.isActive).length} active'),
      Stat('Verified payments', '₹ ${paid.toStringAsFixed(2)}',
          Icons.payments_outlined,
          color: AppColors.success,
          path: '/payments',
          caption: '${successful.length} successful payments'),
      Stat(
          'Active subscriptions',
          '${data.subscriptions.where((s) => s.status == 'ACTIVE').length}',
          Icons.card_membership_outlined,
          color: AppColors.warning,
          path: '/subscriptions',
          caption: '${data.subscriptions.length} in total'),
    ];

    final more = <Stat>[
      Stat('Caretaker admins', '${data.admins.length}',
          Icons.admin_panel_settings_outlined,
          path: '/caretaker-admins',
          caption: '${data.admins.where((a) => a.isActive).length} active'),
      Stat('Active services', '${data.services.length}',
          Icons.volunteer_activism_outlined,
          color: AppColors.success, path: '/services'),
      Stat('Average performance', data.performance.averageScore ?? '-',
          Icons.insights_outlined,
          color: AppColors.info,
          path: '/performance',
          caption: '${data.performance.totalReports} reports'),
      Stat('Unread notifications', '${data.notifications.unread}',
          Icons.mark_email_unread_outlined,
          color: AppColors.warning,
          path: '/notifications',
          caption: 'Across all users'),
    ];

    Widget grid(List<Stat> stats) => ResponsiveGrid(
          minWidth: 220,
          children: [
            for (final stat in stats)
              StatCard(stat, onTap: () => goTo(context, stat.path!)),
          ],
        );

    Widget task(String label, int count, IconData icon, Color color,
            String path) =>
        InkWell(
          onTap: () => goTo(context, path),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Row(
              children: [
                AdminIconTile(icon, size: 36, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(label,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600)),
                ),
                Text('$count',
                    style: TextStyle(
                        color: color,
                        fontSize: 18,
                        fontWeight: FontWeight.w700)),
                const SizedBox(width: 6),
                const Icon(Icons.chevron_right_rounded,
                    size: 19, color: AppColors.textSubtle),
              ],
            ),
          ),
        );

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

    const gap = SizedBox(height: 16);

    return [
      Container(
        margin: const EdgeInsets.only(bottom: 18),
        padding: const EdgeInsets.fromLTRB(24, 20, 20, 20),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primaryLight, AppColors.primary],
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: AppColors.heroShadow,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text('Super Admin',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(height: 10),
                  Text('Hello, $name \u{1F44B}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  const Text('Compassionate care, managed with ease',
                      style: TextStyle(color: Color(0xE6FFFFFF), fontSize: 13)),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Icon(Icons.favorite_border_rounded,
                  color: Colors.white, size: 52),
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primaryDark,
                side: BorderSide.none,
              ),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Refresh'),
              onPressed: reload,
            ),
          ],
        ),
      ),
      grid(kpis),
      gap,
      SplitRow(
        main: BarChartCard(
          title: 'Verified payments - last 6 months',
          bars: _monthlyPayments(data.payments),
        ),
        side: Panel(
          title: 'Pending actions',
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: SizedBox(
            height: 260,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  task('Care requests to review', awaiting,
                      Icons.pending_actions_rounded, AppColors.warning,
                      '/care-requests'),
                  task('Documents to verify', pendingDocuments,
                      Icons.description_outlined, AppColors.info,
                      '/documents'),
                  task('Payments to verify', pendingPayments,
                      Icons.payments_outlined, AppColors.success, '/payments'),
                  task('Open complaints', openComplaints,
                      Icons.report_problem_outlined, AppColors.danger,
                      '/complaints'),
                ],
              ),
            ),
          ),
        ),
      ),
      gap,
      ResponsiveGrid(
        minWidth: 320,
        maxColumns: 3,
        children: [
          BreakdownCard(
              title: 'Care requests',
              counts: Fmt.countBy(data.requests, (r) => r.status)),
          BreakdownCard(
              title: 'Assignments',
              counts: Fmt.countBy(data.assignments, (a) => a.status)),
          BreakdownCard(
              title: 'Complaints',
              counts: Fmt.countBy(data.complaints, (c) => c.status)),
        ],
      ),
      gap,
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
      gap,
      grid(more),
    ];
  }
}
