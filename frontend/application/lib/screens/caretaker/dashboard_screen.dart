import 'package:flutter/material.dart';

import '../../models/assignments/assignment_model.dart';
import '../../models/attendance/attendance_model.dart';
import '../../models/payouts/payout_model.dart';
import '../../models/ratings/rating_model.dart';
import '../../services/app_services.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/navigation/nav_item.dart';
import '../../widgets/simple/advanced_dashboard.dart';
import '../../widgets/simple/simple_design.dart' show SimpleCard;
import '../shared/context_ext.dart';
import '../shared/simple_cards.dart';
import 'jobs_screen.dart';
import 'start_service_screen.dart';

class _Data {
  const _Data(this.jobs, this.attendance, this.pay, this.ratings);
  final List<AssignmentModel> jobs;
  final List<AttendanceModel> attendance;
  final PayoutSummary pay;
  final List<RatingModel> ratings;
}

/// Caretaker home: today's shift, new jobs, work, earnings and rating.
class CaretakerDashboardScreen extends StatelessWidget {
  const CaretakerDashboardScreen({super.key});

  static Future<_Data> _load(AppServices s) async {
    Future<T> safe<T>(Future<T> f, T fallback) async {
      try {
        return await f;
      } catch (_) {
        return fallback;
      }
    }

    final r = await Future.wait<dynamic>([
      safe(s.assignments.mine(), const <AssignmentModel>[]),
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
    return _Data(
      r[0] as List<AssignmentModel>,
      r[1] as List<AttendanceModel>,
      r[2] as PayoutSummary,
      r[3] as List<RatingModel>,
    );
  }

  static String _clock(String? raw) {
    final d = DateTime.tryParse(raw ?? '');
    if (d != null) {
      final l = d.toLocal();
      return '${Fmt.two(l.hour)}:${Fmt.two(l.minute)}';
    }
    return Fmt.time(raw) ?? '-';
  }

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    return AsyncView<_Data>(
      load: () => _load(services),
      builder: (context, d, reload) {
        final t = Theme.of(context).textTheme;
        final newJobs = d.jobs.where((j) => j.status == 'ASSIGNED').toList();
        final accepted = d.jobs.where((j) => j.status == 'ACCEPTED').toList();
        final completed = d.jobs.where((j) => j.status == 'COMPLETED').length;
        final avg = d.ratings.isEmpty
            ? 0.0
            : d.ratings.map((r) => r.rating).reduce((a, b) => a + b) /
                d.ratings.length;

        final now = DateTime.now();
        final today = Fmt.apiDate(now);
        final todayRecord = d.attendance
            .where((a) => a.attendanceDate.startsWith(today))
            .firstOrNull;
        final checkedIn = (todayRecord?.checkIn ?? '').isNotEmpty;
        final checkedOut = (todayRecord?.checkOut ?? '').isNotEmpty;
        final month = d.attendance.where((a) {
          final x = DateTime.tryParse(a.attendanceDate);
          return x != null && x.year == now.year && x.month == now.month;
        }).toList();
        final presentDays = month.where((a) => a.status == 'PRESENT').length;
        final hours = month.fold<double>(
            0, (s, a) => s + (double.tryParse(a.workingHours) ?? 0));
        double n(String v) => double.tryParse(v) ?? 0;

        return DashPage(
          onRefresh: reload,
          children: [
            DashHeader(
              subtitle: newJobs.isEmpty
                  ? 'Have a good working day'
                  : 'You have ${newJobs.length} new job request(s)',
              kpis: [
                HeaderKpi('New jobs', '${newJobs.length}',
                    Icons.fiber_new_rounded),
                HeaderKpi('Ongoing', '${accepted.length}',
                    Icons.work_history_rounded),
                HeaderKpi('Completed', '$completed', Icons.task_alt_rounded),
              ],
            ),
            const DashTitle("Today's shift"),
            SimpleCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: checkedIn ? AppColors.successBg : AppColors.tonal,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                            checkedIn
                                ? Icons.how_to_reg_rounded
                                : Icons.fingerprint_rounded,
                            color: checkedIn
                                ? AppColors.success
                                : AppColors.primary),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                checkedOut
                                    ? 'Done for today'
                                    : checkedIn
                                        ? 'Checked in at ${_clock(todayRecord?.checkIn)}'
                                        : 'Not checked in yet',
                                style: t.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700)),
                            Text(
                                '$presentDays days present this month - ${hours.toStringAsFixed(1)} h',
                                style: t.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (!checkedOut) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => switchTab(context, '/attendance'),
                            icon: Icon(checkedIn
                                ? Icons.logout_rounded
                                : Icons.login_rounded),
                            label: Text(checkedIn ? 'Check out' : 'Check in'),
                          ),
                        ),
                        if (accepted.isNotEmpty) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                if (await StartServicePage.open(context)) {
                                  await reload();
                                }
                              },
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: const Text('Start service'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (newJobs.isNotEmpty) ...[
              const DashTitle('New job requests',
                  link: 'All jobs', path: '/assignments'),
              for (final j in newJobs.take(3))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: JobCard(job: j, reload: reload),
                ),
            ],
            const DashTitle('My earnings', link: 'Payments', path: '/payouts'),
            SplitBarCard(
              title: 'Payments from admin',
              segments: [
                Segment('Received', n(d.pay.paidAmount), AppColors.success),
                Segment('To receive', n(d.pay.pendingAmount), AppColors.warning),
                Segment('Requested', n(d.pay.requestedAmount), AppColors.info),
              ],
              action: d.pay.pendingCount > d.pay.requestedCount
                  ? 'Request payment'
                  : 'See payments',
              path: '/payouts',
            ),
            const DashTitle('My rating', link: 'Reviews', path: '/ratings'),
            SimpleCard(
              onTap: () => goTo(context, '/ratings'),
              child: Row(
                children: [
                  Text(d.ratings.isEmpty ? '-' : avg.toStringAsFixed(1),
                      style: t.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryDeep)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SimpleCards.stars(avg.round(), size: 20),
                        Text(
                            d.ratings.isEmpty
                                ? 'No ratings yet'
                                : '${d.ratings.length} review(s) from families',
                            style: t.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const DashTitle('Shortcuts'),
            const ShortcutGrid([
              Shortcut(Icons.badge_outlined, 'My jobs', path: '/assignments'),
              Shortcut(Icons.how_to_reg_outlined, 'Attendance',
                  path: '/attendance'),
              Shortcut(Icons.timeline_rounded, 'Service tracking',
                  path: '/service-tracking'),
              Shortcut(Icons.account_balance_wallet_outlined, 'Payments',
                  path: '/payouts'),
              Shortcut(Icons.schedule_rounded, 'Availability',
                  path: '/availability'),
              Shortcut(Icons.insights_outlined, 'Performance',
                  path: '/performance'),
              Shortcut(Icons.star_outline_rounded, 'Ratings', path: '/ratings'),
              Shortcut(Icons.account_circle_outlined, 'Profile',
                  path: '/profile'),
            ]),
          ],
        );
      },
    );
  }
}
