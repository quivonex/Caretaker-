import 'package:flutter/material.dart';

import '../../l10n/app_language.dart';
import '../../models/assignments/assignment_model.dart';
import '../../models/attendance/attendance_model.dart';
import '../../models/payouts/payout_model.dart';
import '../../models/ratings/rating_model.dart';
import '../../services/app_services.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/navigation/nav_item.dart';
import '../../widgets/simple/motion.dart';
import '../../widgets/simple/showcase_dashboard.dart';
import '../shared/context_ext.dart';
import 'jobs_screen.dart';
import 'start_service_screen.dart';

class _Data {
  const _Data(this.jobs, this.attendance, this.pay, this.ratings);
  final List<AssignmentModel>? jobs;
  final List<AttendanceModel>? attendance;
  final PayoutSummary? pay;
  final List<RatingModel>? ratings;
}

/// Caretaker home in the showcase style: header with today's numbers,
/// today's shift with check in, new job request, today's schedule,
/// earnings and rating, quick actions.
class CaretakerDashboardScreen extends StatelessWidget {
  const CaretakerDashboardScreen({super.key});

  static Future<_Data> _load(AppServices s) async {
    Object? firstError;
    int failCount = 0;

    Future<T?> fetch<T>(Future<T> f) async {
      try {
        return await f;
      } catch (e) {
        firstError ??= e;
        failCount++;
        return null;
      }
    }

    final r = await Future.wait<dynamic>([
      fetch(s.assignments.mine()),
      fetch(s.attendance.mine()),
      fetch(s.payouts.mine()),
      fetch(s.ratings.receivedByMe()),
    ]);

    if (failCount == 4) {
      throw firstError ?? Exception('Failed to load dashboard data');
    }

    return _Data(
      r[0] as List<AssignmentModel>?,
      r[1] as List<AttendanceModel>?,
      r[2] as PayoutSummary?,
      r[3] as List<RatingModel>?,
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
        final jobs = d.jobs ?? const [];
        final ratings = d.ratings ?? const [];
        final attendance = d.attendance ?? const [];

        final newJobs = jobs.where((j) => j.status == 'ASSIGNED').toList();
        final accepted = jobs.where((j) => j.status == 'ACCEPTED').toList();
        final completed = jobs.where((j) => j.status == 'COMPLETED').length;
        final avg = ratings.isEmpty
            ? 0.0
            : ratings.map((r) => r.rating).reduce((a, b) => a + b) /
                ratings.length;

        final now = DateTime.now();
        final today = Fmt.apiDate(now);
        final todayRecord = attendance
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
            subtitle: '',
            stats: [
              HeroStat(Icons.assignment_outlined, 'Today',
                  d.jobs == null ? 'Could not load' : '${schedule.length}',
                  path: '/assignments'),
              HeroStat(Icons.check_circle_rounded, 'Completed',
                  d.jobs == null ? 'Could not load' : '$completed',
                  color: AppColors.success, path: '/assignments'),
              HeroStat(Icons.star_rounded, 'Rating',
                  d.ratings == null ? 'Could not load' : (ratings.isEmpty ? '-' : avg.toStringAsFixed(1)),
                  color: AppColors.orangeAccent, path: '/ratings'),
              HeroStat(Icons.currency_rupee_rounded, 'Earnings',
                  d.pay == null ? 'Could not load' : rupees(n(d.pay!.paidAmount)),
                  color: AppColors.orangeAccent, path: '/payouts'),
            ],
          ),
          children: [
            const SizedBox(height: 14),
            ShiftCard(
              title: "Today's Shift",
              line: d.attendance == null
                  ? 'Could not load attendance'
                  : checkedOut
                      ? 'Done for today (${_clock(todayRecord?.checkIn)} - ${_clock(todayRecord?.checkOut)})'
                      : checkedIn
                          ? 'Checked in at ${_clock(todayRecord?.checkIn)}'
                          : 'Uses GPS and live selfie',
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
              JobRequestCard(
                title: newJobs.length == 1
                    ? 'New Job Request'
                    : '${newJobs.length} New Job Requests',
                lines: [
                  trArgs('Patient {0}', [newJobs.first.patientName ?? '-']),
                  trArgs('Service {0}', [newJobs.first.serviceName ?? '-']),
                  if (when(newJobs.first).isNotEmpty) when(newJobs.first),
                ],
                onTap: () => switchTab(context, '/assignments'),
                onAccept: () =>
                    JobCard.respond(context, newJobs.first, true, reload),
                onReject: () =>
                    JobCard.respond(context, newJobs.first, false, reload),
              ),
            ],
            const SizedBox(height: 12),
            if (d.jobs == null)
              const ScheduleCard([], empty: 'Could not load jobs')
            else if (schedule.isEmpty)
              const ScheduleCard([], empty: 'No accepted jobs right now')
            else ...[
              NextVisitCard(
                time: Fmt.time(schedule.first.preferredTime) ??
                    (when(schedule.first).isEmpty
                        ? 'Time not set'
                        : when(schedule.first)),
                title: [
                  schedule.first.patientName,
                  schedule.first.serviceName,
                  if (!(schedule.first.preferredDate ?? '').startsWith(today))
                    Fmt.date(schedule.first.preferredDate),
                ].whereType<String>().join(' - '),
                label: _running.contains(schedule.first.workStatus)
                    ? 'Ongoing'
                    : 'Upcoming',
                labelColor: _running.contains(schedule.first.workStatus)
                    ? AppColors.success
                    : AppColors.info,
                onTap: () => switchTab(context, '/assignments'),
                onNavigate: schedule.first.visitAddress == null
                    ? null
                    : () => JobCard.navigate(
                        context, schedule.first.visitAddress!),
                onCall: (schedule.first.customerPhone ?? '').isEmpty
                    ? null
                    : () =>
                        JobCard.call(context, schedule.first.customerPhone!),
              ),
              if (schedule.length > 1) ...[
                ShowTitle('Later', path: '/assignments'),
                ScheduleCard([
                  for (final j in schedule.skip(1).take(3))
                    ScheduleItem(
                      when(j).isEmpty ? 'Time not set' : when(j),
                      j.patientName ?? j.serviceName ?? 'Patient',
                      _running.contains(j.workStatus) ? 'Ongoing' : 'Upcoming',
                      _running.contains(j.workStatus)
                          ? AppColors.success
                          : AppColors.info,
                      onTap: () => switchTab(context, '/assignments'),
                    ),
                ]),
              ],
            ],
            const SizedBox(height: 12),
            MiniStatRow([
              HeroStat(Icons.account_balance_wallet_outlined, 'To receive',
                  d.pay == null ? 'Could not load' : rupees(n(d.pay!.pendingAmount)),
                  color: AppColors.success, path: '/payouts'),
              HeroStat(Icons.star_rounded, 'Your Rating',
                  d.ratings == null ? 'Could not load' : (ratings.isEmpty ? '-' : avg.toStringAsFixed(1)),
                  color: AppColors.orangeAccent, path: '/ratings'),
            ]),
            const ShowTitle('Quick Actions', link: null),
            const QuickActionsGrid([
              QuickItem(Icons.badge_outlined, 'My Jobs', Accents.teal,
                  path: '/assignments'),
              QuickItem(Icons.how_to_reg_outlined, 'Attendance',
                  Accents.blue, path: '/attendance'),
              QuickItem(Icons.timeline_rounded, 'Tracking', Accents.violet,
                  path: '/service-tracking'),
              QuickItem(Icons.account_balance_wallet_outlined, 'Payments',
                  Accents.green, path: '/payouts'),
              QuickItem(Icons.schedule_rounded, 'Availability',
                  Accents.cyan, path: '/availability'),
              QuickItem(Icons.star_outline_rounded, 'Ratings',
                  Accents.amber, path: '/ratings'),
            ]),
          ],
        );
      },
    );
  }
}
