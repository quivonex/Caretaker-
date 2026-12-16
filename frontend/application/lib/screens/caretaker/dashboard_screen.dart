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
    show HeroBanner, QuickAction, QuickActionGrid, SeeAllTitle, SimpleSectionTitle;
import '../../widgets/simple/dashboard_blocks.dart';
import '../shared/context_ext.dart';
import 'jobs_screen.dart';

/// Caretaker home, built around the working day: today's shift, new job
/// requests, work counts, earnings, rating and quick actions.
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

    // Today's shift and this month's attendance.
    final now = DateTime.now();
    final today = Fmt.apiDate(now);
    final todayRecord = attendance
        .where((a) => a.attendanceDate.startsWith(today))
        .firstOrNull;
    final checkedIn = (todayRecord?.checkIn ?? '').isNotEmpty;
    final checkedOut = (todayRecord?.checkOut ?? '').isNotEmpty;
    final thisMonth = attendance.where((a) {
      final d = DateTime.tryParse(a.attendanceDate);
      return d != null && d.year == now.year && d.month == now.month;
    }).toList();
    final presentDays = thisMonth.where((a) => a.status == 'PRESENT').length;
    final hours = thisMonth.fold<double>(
        0, (sum, a) => sum + (double.tryParse(a.workingHours) ?? 0));
    final accepted = jobs.where((j) => j.status == 'ACCEPTED').length;
    final completed = jobs.where((j) => j.status == 'COMPLETED').length;
    String clock(String? raw) {
      final d = DateTime.tryParse(raw ?? '');
      if (d != null) {
        final l = d.toLocal();
        return '${Fmt.two(l.hour)}:${Fmt.two(l.minute)}';
      }
      return Fmt.time(raw) ?? '-';
    }

    return DashboardData(
      stats: const [],
      layout: [
        ProgressCard(
          icon: checkedIn ? Icons.how_to_reg_rounded : Icons.fingerprint_rounded,
          title: "Today's shift",
          value: checkedOut
              ? 'Done for today (${clock(todayRecord?.checkIn)} - ${clock(todayRecord?.checkOut)})'
              : checkedIn
                  ? 'Checked in at ${clock(todayRecord?.checkIn)}'
                  : 'Not checked in yet',
          progress: now.day == 0 ? 0 : presentDays / now.day,
          caption: '$presentDays day${presentDays == 1 ? '' : 's'} present this month - '
              '${hours.toStringAsFixed(1)} h worked',
          action: checkedOut ? null : (checkedIn ? 'Check Out' : 'Check In'),
          path: '/attendance',
        ),
        if (newJobs.isNotEmpty) ...[
          const SizedBox(height: 14),
          Builder(
            builder: (context) => HeroBanner(
              newJobs.length == 1
                  ? 'You have 1 new\njob request'
                  : 'You have ${newJobs.length} new\njob requests',
              action: 'View Jobs',
              onAction: () => switchTab(context, '/assignments'),
            ),
          ),
        ],
        const SimpleSectionTitle('My work'),
        StatStrip([
          Stat('New', '${newJobs.length}', Icons.fiber_new_outlined,
              path: '/assignments'),
          Stat('Accepted', '$accepted', Icons.assignment_turned_in_outlined,
              path: '/assignments'),
          Stat('Completed', '$completed', Icons.task_alt_outlined,
              path: '/assignments'),
        ]),
        const SimpleSectionTitle('My earnings'),
        MoneyCard(
          title: '${pay.paidCount} paid - ${pay.pendingCount} pending',
          leftLabel: 'Paid to you',
          left: pay.paidAmount,
          rightLabel: 'Pending',
          right: pay.pendingAmount,
          path: '/payouts',
        ),
        const SimpleSectionTitle('My rating'),
        RatingCard(average: avg, count: ratings.length, path: '/ratings'),
        _QuickActions(newJobs: newJobs.length),
        if (newJobs.isNotEmpty) ...[
          Builder(
            builder: (context) => SeeAllTitle('New job requests',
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
