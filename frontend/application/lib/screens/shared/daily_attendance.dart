import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../models/assignments/assignment_model.dart';
import '../../models/attendance/attendance_model.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/navigation/nav_item.dart';
import '../../widgets/simple/simple_design.dart' show SimpleCard;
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

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return AsyncView<List<DayAttendance>>(
      load: () => context.services.attendance.byAssignment(job.id),
      builder: (context, rows, reload) {
        final days = rows.reversed.toList();
        final present = rows.where((d) => d.status == 'PRESENT').length;
        final today = Fmt.apiDate(DateTime.now());
        final todayRow = rows.where((d) => d.date == today).firstOrNull;
        return ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Text('Daily attendance', style: t.titleLarge),
            Text(
                '${job.patientName ?? 'Patient'} - ${careBasisLabel(job.careBasis)}'
                ' - $present of ${rows.length} day(s) present',
                style: t.bodySmall),
            const SizedBox(height: 12),
            if (todayRow != null && todayRow.status == 'NOT_MARKED')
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
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SimpleCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(Fmt.date(d.date) ?? d.date, style: t.titleSmall),
                          Text(
                              d.checkInTime == null
                                  ? (d.status == 'NOT_MARKED'
                                      ? 'Not marked yet'
                                      : 'No check-in')
                                  : 'In ${d.checkInTime}  Out ${d.checkOutTime ?? '-'}',
                              style: t.bodySmall),
                        ],
                      ),
                    ),
                    StatusChip(d.status == 'NOT_MARKED' ? 'Today' : d.status),
                  ]),
                ),
              ),
          ],
        );
      },
    );
  }
}
