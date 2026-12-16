import 'package:flutter/material.dart';

import '../../models/assignments/assignment_model.dart';
import '../../models/attendance/attendance_model.dart';
import '../../models/payouts/payout_model.dart';
import '../../models/ratings/rating_model.dart';
import '../../services/app_services.dart';
import '../../utils/helpers.dart';
import '../../widgets/cards/dashboard_view.dart';
import '../../widgets/cards/stat_card.dart';
import '../../widgets/navigation/nav_item.dart';
import '../../widgets/simple/simple_design.dart'
    show QuickAction, QuickActionGrid, SeeAllTitle;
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
          Builder(
            builder: (context) => SeeAllTitle('Recent Activity',
                onSeeAll: () => switchTab(context, '/assignments')),
          ),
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
      banner: 'Caring Hands,\nHappy Homes',
      bannerAction: 'Check In',
      onBannerAction: (context) => goTo(context, '/attendance'),
      load: () => _load(services),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.newJobs});

  final int newJobs;

  @override
  Widget build(BuildContext context) {
    void open(String path) => goTo(context, path);
    return QuickActionGrid([
      QuickAction(Icons.badge_outlined, 'My Jobs', () => open('/assignments'),
          hint: newJobs > 0
              ? '$newJobs new request(s) waiting for you'
              : 'Your accepted and past jobs'),
      QuickAction(Icons.how_to_reg_outlined, 'Attendance',
          () => open('/attendance'),
          hint: 'Check in and check out'),
      QuickAction(Icons.timeline_rounded, 'Service Tracking',
          () => open('/service-tracking'),
          hint: 'Track your running service'),
      QuickAction(Icons.account_balance_wallet_outlined, 'Payments',
          () => open('/payouts'),
          hint: 'See what you have earned'),
      QuickAction(Icons.star_outline_rounded, 'Ratings', () => open('/ratings'),
          hint: 'Read feedback from families'),
    ]);
  }
}
