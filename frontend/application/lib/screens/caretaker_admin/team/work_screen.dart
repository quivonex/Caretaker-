import 'package:flutter/material.dart' hide Text;

import '../../../l10n/tr_text.dart';
import '../../../models/assignments/assignment_model.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/helpers.dart';
import '../../../widgets/common/async_view.dart';
import '../../../widgets/common/status_chip.dart';
import '../../../widgets/simple/motion.dart';
import '../../../widgets/simple/simple_design.dart' show IconTile, SimpleCard;
import '../../shared/context_ext.dart';
import '../../../widgets/simple/simple_list.dart';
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
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final api = context.services.team;
    final t = Theme.of(context).textTheme;
    return AsyncView<List<AssignmentModel>>(
      load: () => api.teamWork(),
      builder: (context, all, reload) {
        final q = _search.text.trim().toLowerCase();
        final items = (_status == null
                ? all.where((a) => a.status != 'TAKEN')
                : all.where((a) => a.status == _status))
            .where((a) =>
                q.isEmpty ||
                '${a.caretakerName ?? ''} ${a.caretakerEmail} ${a.patientName ?? ''} ${a.serviceName ?? ''}'
                    .toLowerCase()
                    .contains(q))
            .toList();
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              StatTiles([
                StatTileData('Waiting',
                    '${all.where((a) => a.status == 'ASSIGNED').length}',
                    icon: Icons.hourglass_top_rounded, color: Accents.orange,
                    onTap: () => setState(() => _status = 'ASSIGNED')),
                StatTileData('Ongoing',
                    '${all.where((a) => a.status == 'ACCEPTED').length}',
                    icon: Icons.directions_run_rounded, color: Accents.blue,
                    onTap: () => setState(() => _status = 'ACCEPTED')),
                StatTileData('Completed',
                    '${all.where((a) => a.status == 'COMPLETED').length}',
                    icon: Icons.task_alt_rounded, color: Accents.green,
                    onTap: () => setState(() => _status = 'COMPLETED')),
              ]),
              const SizedBox(height: 10),
              FilterSearchBar(
                controller: _search,
                onSearch: (_) => setState(() {}),
                hint: 'Search caretaker or patient',
                onRefresh: reload,
                activeLabel: _status == null
                    ? null
                    : _filters.firstWhere((f) => f.$1 == _status).$2,
                choices: [
                  for (final f in _filters.skip(1))
                    FilterChoice(f.$2, selected: _status == f.$1),
                ],
                onPick: (i) => setState(
                    () => _status = i < 0 ? null : _filters[i + 1].$1),
              ),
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
                          IconTile(Icons.engineering_outlined,
                              size: 38, color: AppColors.status(a.status)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(a.caretakerName ?? a.caretakerEmail,
                                style: t.titleSmall),
                          ),
                          StatusChip(a.status),
                        ]),
                        InfoLine(Icons.medical_services_outlined,
                            '${a.serviceName ?? ''} - ${a.patientName ?? ''}'),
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
