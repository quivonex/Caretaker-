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
import '../../widgets/simple/showcase_dashboard.dart';
import '../shared/context_ext.dart';
import 'start_service_screen.dart';

class _Data {
  const _Data(this.jobs, this.attendance, this.pay, this.ratings);
  final List<AssignmentModel> jobs;
  final List<AttendanceModel> attendance;
  final PayoutSummary pay;
  final List<RatingModel> ratings;
}

/// Caretaker home in the showcase style: header with today's numbers,
/// today's shift with check in, new job request, today's schedule,
/// earnings and rating, quick actions.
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

  static const _running = {'ON_THE_WAY', 'REACHED', 'IN_PROGRESS'};

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    return AsyncView<_Data>(
      load: () => _load(services),
      builder: (context, d, reload) {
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
        double n(String v) => double.tryParse(v) ?? 0;

        // Today's visits: accepted jobs for today, else all running jobs.
        final todays = accepted
            .where((j) => (j.preferredDate ?? '').startsWith(today))
            .toList();
        final schedule = (todays.isNotEmpty ? todays : accepted)
          ..sort((a, b) =>
              (a.preferredTime ?? '').compareTo(b.preferredTime ?? ''));

        String when(AssignmentModel j) {
          final time = Fmt.time(j.preferredTime);
          final date = (j.preferredDate ?? '').startsWith(today)
              ? 'Today'
              : Fmt.date(j.preferredDate);
          return [date, time].whereType<String>().join(', ');
        }

        return ShowPage(
          onRefresh: reload,
          header: ShowHeroHeader(
            subtitle: 'Caretaker',
            stats: [
              HeroStat(Icons.assignment_outlined, 'Today',
                  '${schedule.length} Jobs',
                  path: '/assignments'),
              HeroStat(Icons.check_circle_rounded, 'Completed',
                  '$completed Jobs',
                  color: AppColors.success, path: '/assignments'),
              HeroStat(Icons.star_rounded, 'Rating',
                  d.ratings.isEmpty ? '-' : avg.toStringAsFixed(1),
                  color: AppColors.orangeAccent, path: '/ratings'),
              HeroStat(Icons.currency_rupee_rounded, 'Earnings',
                  rupees(n(d.pay.paidAmount)),
                  color: AppColors.orangeAccent, path: '/payouts'),
            ],
          ),
          children: [
            const SizedBox(height: 14),
            ShiftCard(
              title: "Today's Shift",
              line: checkedOut
                  ? 'Done for today (${_clock(todayRecord?.checkIn)} - ${_clock(todayRecord?.checkOut)})'
                  : checkedIn
                      ? 'Checked in at ${_clock(todayRecord?.checkIn)}'
                      : 'Not checked in yet',
              done: checkedOut,
              button: checkedOut ? null : (checkedIn ? 'Check Out' : 'Check In'),
              onPressed: () => switchTab(context, '/attendance'),
              secondary: accepted.isEmpty || checkedOut ? null : 'Start service',
              onSecondary: () async {
                if (await StartServicePage.open(context)) await reload();
              },
            ),
            if (newJobs.isNotEmpty) ...[
              const SizedBox(height: 12),
              HighlightBanner(
                icon: Icons.campaign_rounded,
                title: newJobs.length == 1
                    ? 'New Job Request'
                    : '${newJobs.length} New Job Requests',
                lines: [
                  'Patient: ${newJobs.first.patientName ?? '-'}',
                  'Service: ${newJobs.first.serviceName ?? '-'}',
                ],
                onTap: () => switchTab(context, '/assignments'),
              ),
            ],
            ShowTitle(todays.isNotEmpty ? "Today's Schedule" : 'My Schedule',
                path: '/assignments'),
            ScheduleCard(
              [
                for (final j in schedule.take(4))
                  ScheduleItem(
                    when(j).isEmpty ? 'Time not set' : when(j),
                    j.patientName ?? j.serviceName ?? 'Patient',
                    _running.contains(j.workStatus) ? 'Ongoing' : 'Upcoming',
                    _running.contains(j.workStatus)
                        ? AppColors.success
                        : AppColors.info,
                    onTap: () => switchTab(context, '/assignments'),
                  ),
              ],
              empty: 'No accepted jobs right now',
            ),
            const SizedBox(height: 12),
            MiniStatRow([
              HeroStat(Icons.account_balance_wallet_outlined, 'To receive',
                  rupees(n(d.pay.pendingAmount)),
                  color: AppColors.success, path: '/payouts'),
              HeroStat(Icons.star_rounded, 'Your Rating',
                  d.ratings.isEmpty ? '-' : avg.toStringAsFixed(1),
                  color: AppColors.orangeAccent, path: '/ratings'),
            ]),
            const ShowTitle('Quick Actions', link: null),
            const QuickActionsGrid([
              QuickItem(Icons.badge_outlined, 'My Jobs', AppColors.primary,
                  path: '/assignments'),
              QuickItem(Icons.how_to_reg_outlined, 'Attendance',
                  AppColors.info, path: '/attendance'),
              QuickItem(Icons.timeline_rounded, 'Tracking', AppColors.success,
                  path: '/service-tracking'),
              QuickItem(Icons.account_balance_wallet_outlined, 'Payments',
                  AppColors.orangeAccent, path: '/payouts'),
              QuickItem(Icons.schedule_rounded, 'Availability',
                  AppColors.primary, path: '/availability'),
              QuickItem(Icons.star_outline_rounded, 'Ratings',
                  AppColors.orangeAccent, path: '/ratings'),
            ]),
          ],
        );
      },
    );
  }
}
