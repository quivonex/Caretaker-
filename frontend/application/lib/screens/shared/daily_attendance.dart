import 'package:flutter/material.dart';

import '../../models/assignments/assignment_model.dart';
import '../../models/attendance/attendance_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/navigation/nav_item.dart';
import 'context_ext.dart';
import 'options.dart';

/// Weekly / monthly job: one row per day from the start date, present or
/// absent, with a button to mark today.
Future<void> showDailyAttendance(BuildContext context, AssignmentModel job) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheet) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        maxChildSize: 0.95,
        builder: (_, controller) => _DailyAttendance(job, controller),
      ),
    );

class _DailyAttendance extends StatelessWidget {
  const _DailyAttendance(this.job, this.controller);

  final AssignmentModel job;
  final ScrollController controller;

  /// Days of the job up to today, newest first.
  List<DateTime> _days() {
    final start = DateTime.tryParse(job.preferredDate ?? '');
    if (start == null) return const [];
    final total = (job.durationDays ?? (job.careBasis == 'WEEKLY' ? 7 : 30))
        .clamp(1, 366);
    final today = DateTime.now();
    final last = DateTime(today.year, today.month, today.day);
    return [
      for (var i = 0; i < total; i++)
        if (!DateTime(start.year, start.month, start.day + i).isAfter(last))
          DateTime(start.year, start.month, start.day + i),
    ].reversed.toList();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return AsyncView<List<AttendanceModel>>(
      load: () => context.services.attendance.byAssignment(job.id),
      builder: (context, records, reload) {
        final byDate = {
          for (final a in records) a.attendanceDate.split('T').first: a
        };
        final days = _days();
        final present = days.where((d) => byDate[Fmt.apiDate(d)] != null).length;
        final today = Fmt.apiDate(DateTime.now());
        return ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Text('Daily attendance', style: t.titleLarge),
            Text(
                '${job.patientName ?? 'Patient'} - ${careBasisLabel(job.careBasis)}'
                ' - $present of ${days.length} day(s) present',
                style: t.bodySmall),
            const SizedBox(height: 12),
            if (byDate[today] == null)
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  goTo(context, '/attendance');
                },
                icon: const Icon(Icons.how_to_reg_outlined),
                label: const Text("Mark today's attendance"),
              ),
            const SizedBox(height: 8),
            if (days.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 24),
                child: Text('The job has not started yet.',
                    textAlign: TextAlign.center),
              ),
            for (final d in days)
              _DayRow(date: d, record: byDate[Fmt.apiDate(d)],
                  isToday: Fmt.apiDate(d) == today),
          ],
        );
      },
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({required this.date, this.record, required this.isToday});

  final DateTime date;
  final AttendanceModel? record;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final r = record;
    final status = r?.status ?? (isToday ? 'PENDING' : 'ABSENT');
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(Fmt.date(Fmt.apiDate(date)) ?? '', style: t.titleSmall),
              Text(
                  r == null
                      ? (isToday ? 'Not marked yet' : 'No attendance')
                      : 'In ${_clock(r.checkIn)}  Out ${_clock(r.checkOut)}',
                  style: t.bodySmall),
            ],
          ),
        ),
        StatusChip(isToday && r == null ? 'Today' : status),
      ]),
    );
  }
}

/// "2026-12-21T09:05:00+05:30" -> "09:05".
String _clock(String? iso) {
  final d = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
  return d == null ? '-' : '${Fmt.two(d.hour)}:${Fmt.two(d.minute)}';
}
