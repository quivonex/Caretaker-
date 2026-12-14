import 'package:flutter/material.dart';

import '../../models/assignments/assignment_model.dart';
import '../../models/attendance/attendance_model.dart';
import '../../models/payouts/payout_model.dart';
import '../../models/ratings/rating_model.dart';
import '../../services/app_services.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/cards/dashboard_view.dart';
import '../../widgets/cards/stat_card.dart';
import '../../widgets/navigation/nav_item.dart';
import '../../widgets/simple/simple_design.dart'
    show SimpleCard, SimpleSectionTitle;
import '../shared/context_ext.dart';
import 'jobs_screen.dart';

/// Caretaker home: new requests to answer, today's work, money and rating.
class CaretakerDashboardScreen extends StatelessWidget {
  const CaretakerDashboardScreen({super.key});

  Future<DashboardData> _load(AppServices s) async {
    // One failing list (e.g. no ratings yet) must not break the home page.
    Future<T> safe<T>(Future<T> f, T fallback) async {
      try {
        return await f;
      } catch (_) {
        return fallback;
      }
    }
    final results = await Future.wait<dynamic>([
      s.assignments.mine(),
      safe(s.attendance.mine(), const <AttendanceModel>[]),
      safe(
          s.payouts.mine(),
          const PayoutSummary(
              pendingAmount: '0.00',
              paidAmount: '0.00',
              pendingCount: 0,
              paidCount: 0,
              items: [])),
      safe(s.ratings.receivedByMe(), const <RatingModel>[]),
    ]);
    final jobs = results[0] as List<AssignmentModel>;
    final attendance = results[1] as List<AttendanceModel>;
    final pay = results[2] as PayoutSummary;
    final ratings = results[3] as List<RatingModel>;

    final newJobs = jobs.where((j) => j.status == 'ASSIGNED').toList();
    final avg = ratings.isEmpty
        ? null
        : ratings.map((r) => r.rating).reduce((a, b) => a + b) / ratings.length;

    return DashboardData(
      highlight: newJobs.isNotEmpty
          ? Stat('${newJobs.length} new request(s)',
              'Open Jobs to accept or reject.', Icons.notification_important_outlined,
              path: '/assignments')
          : null,
      top: [_QuickActions(newJobs: newJobs.length)],
      stats: [
        Stat('New requests', '${newJobs.length}', Icons.fiber_new_outlined,
            path: '/assignments'),
        Stat('Accepted', '${jobs.where((j) => j.status == 'ACCEPTED').length}',
            Icons.assignment_turned_in_outlined,
            path: '/assignments'),
        Stat('Completed',
            '${jobs.where((j) => j.status == 'COMPLETED').length}',
            Icons.task_alt_outlined,
            path: '/assignments'),
        Stat('Days present',
            '${attendance.where((a) => a.status == 'PRESENT').length}',
            Icons.event_available_outlined,
            path: '/attendance'),
        Stat('Payment pending', Fmt.money(pay.pendingAmount) ?? '-',
            Icons.hourglass_bottom_outlined,
            path: '/payouts'),
        Stat('Paid to you', Fmt.money(pay.paidAmount) ?? '-',
            Icons.account_balance_wallet_outlined,
            path: '/payouts'),
        Stat('My rating',
            avg == null ? '-' : '${avg.toStringAsFixed(1)} / 5',
            Icons.star_outline,
            path: '/ratings'),
        Stat('Reviews', '${ratings.length}', Icons.reviews_outlined,
            path: '/ratings'),
      ],
      extra: [
        if (newJobs.isNotEmpty) ...[
          const SimpleSectionTitle('New requests'),
          for (final j in newJobs.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Builder(
                builder: (context) => JobCard(
                  job: j,
                  reload: () async => switchTab(context, '/'),
                ),
              ),
            ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    return DashboardView(
      chip: 'Caretaker',
      title: 'Your work today',
      load: () => _load(services),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.newJobs});

  final int newJobs;

  @override
  Widget build(BuildContext context) {
    final actions = <(IconData, String, String)>[
      (Icons.badge_outlined, newJobs > 0 ? 'Jobs ($newJobs new)' : 'My jobs',
          '/assignments'),
      (Icons.how_to_reg_outlined, 'Mark attendance', '/attendance'),
      (Icons.account_balance_wallet_outlined, 'My payments', '/payouts'),
      (Icons.report_problem_outlined, 'Raise complaint', '/complaints'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SimpleSectionTitle('Quick actions'),
        LayoutBuilder(builder: (context, c) {
          const gap = 10.0;
          final width = (c.maxWidth - gap) / 2;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final a in actions)
                SizedBox(
                  width: width,
                  child: SimpleCard(
                    onTap: () => goTo(context, a.$3),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 16),
                    child: Row(
                      children: [
                        Icon(a.$1, color: AppColors.primary, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(a.$2,
                              style: Theme.of(context).textTheme.labelLarge),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        }),
      ],
    );
  }
}
