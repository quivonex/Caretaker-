import 'package:flutter/material.dart';

import '../../../models/assignments/assignment_model.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/helpers.dart';
import '../../../widgets/common/async_view.dart';
import '../../../widgets/common/status_chip.dart';
import '../../../widgets/simple/simple_design.dart' show SimpleCard;
import '../../shared/context_ext.dart';
import 'common.dart';

/// Caretaker admin: what each caretaker of the team is doing, with the
/// work status the caretaker updates from the app.
class TeamWorkScreen extends StatefulWidget {
  const TeamWorkScreen({super.key});

  @override
  State<TeamWorkScreen> createState() => _TeamWorkScreenState();
}

class _TeamWorkScreenState extends State<TeamWorkScreen> {
  static const _filters = <(String?, String)>[
    (null, 'All'),
    ('ASSIGNED', 'Waiting answer'),
    ('ACCEPTED', 'Ongoing'),
    ('COMPLETED', 'Completed'),
  ];
  String? _status = 'ACCEPTED';

  @override
  Widget build(BuildContext context) {
    final api = context.services.team;
    final t = Theme.of(context).textTheme;
    return AsyncView<List<AssignmentModel>>(
      load: () => api.teamWork(),
      builder: (context, all, reload) {
        final items = _status == null
            ? all.where((a) => a.status != 'TAKEN').toList()
            : all.where((a) => a.status == _status).toList();
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(spacing: 8, children: [
                for (final f in _filters)
                  ChoiceChip(
                    label: Text(f.$2),
                    selected: _status == f.$1,
                    onSelected: (_) => setState(() => _status = f.$1),
                  ),
              ]),
              const SizedBox(height: 12),
              if (items.isEmpty) const EmptyNote('No work here.'),
              for (final a in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SimpleCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(children: [
                          Expanded(
                            child: Text(a.caretakerName ?? a.caretakerEmail,
                                style: t.titleSmall),
                          ),
                          StatusChip(a.status),
                        ]),
                        InfoLine(Icons.medical_services_outlined,
                            '${a.serviceName ?? ''} - ${a.patientName ?? ''} (request #${a.careRequestId})'),
                        InfoLine(Icons.event_outlined,
                            '${Fmt.date(a.preferredDate) ?? '-'} - ${a.durationDays ?? 1} day(s)'),
                        InfoLine(Icons.location_on_outlined, a.visitAddress),
                        if (a.status == 'ACCEPTED' || a.status == 'COMPLETED') ...[
                          const SizedBox(height: 8),
                          _WorkProgress(a.workStatus ?? 'NOT_STARTED'),
                          InfoLine(Icons.notes_outlined, a.workNotes),
                          if (a.workUpdatedAt != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text('Updated ${Fmt.dateTime(a.workUpdatedAt)}',
                                  style: t.bodySmall),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _WorkProgress extends StatelessWidget {
  const _WorkProgress(this.status);
  final String status;

  static const steps = <(String, String)>[
    ('NOT_STARTED', 'Not started'),
    ('ON_THE_WAY', 'On the way'),
    ('REACHED', 'Reached'),
    ('IN_PROGRESS', 'Working'),
    ('COMPLETED', 'Done'),
  ];

  @override
  Widget build(BuildContext context) {
    final index = steps.indexWhere((s) => s.$1 == status);
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: (index < 0 ? 0 : index) / (steps.length - 1),
            minHeight: 6,
            color: index == steps.length - 1 ? AppColors.success : AppColors.primary,
            backgroundColor: AppColors.fieldFill,
          ),
        ),
        const SizedBox(height: 4),
        Text('Work: ${index < 0 ? status : steps[index].$2}', style: t.labelMedium),
      ],
    );
  }
}
