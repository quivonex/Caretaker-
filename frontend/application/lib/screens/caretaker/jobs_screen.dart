import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/assignments/assignment_model.dart';
import '../../models/request/assignment_requests.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/navigation/nav_item.dart';
import '../../widgets/simple/simple_design.dart' show SimpleCard;
import '../../widgets/text_fields/form_field_spec.dart';
import '../shared/context_ext.dart';

/// Caretaker: requests the admin assigned. New ones have Accept / Reject.
/// When another caretaker accepted the same request first it shows
/// "Accepted by another caretaker" and the buttons are hidden.
class CaretakerJobsScreen extends StatelessWidget {
  const CaretakerJobsScreen({super.key});

  static const _tabs = <(String, Set<String>)>[
    ('New', {'ASSIGNED'}),
    ('Accepted', {'ACCEPTED'}),
    ('Completed', {'COMPLETED'}),
    ('Other', {'TAKEN', 'REJECTED', 'CANCELLED'}),
  ];

  @override
  Widget build(BuildContext context) {
    final api = context.services.assignments;
    return AsyncView<List<AssignmentModel>>(
      load: api.mine,
      builder: (context, jobs, reload) => DefaultTabController(
        length: _tabs.length,
        child: Column(
          children: [
            Material(
              color: AppColors.surface,
              child: TabBar(
                // Scrolls so long labels like "Completed (12)" are not cut.
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: [
                  for (final t in _tabs)
                    Tab(
                        text:
                            '${t.$1} (${jobs.where((j) => t.$2.contains(j.status)).length})'),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  for (final t in _tabs)
                    _JobList(
                      jobs: jobs.where((j) => t.$2.contains(j.status)).toList(),
                      reload: reload,
                      empty: t.$1 == 'New'
                          ? 'No new requests. New requests from the admin appear here.'
                          : 'Nothing here yet.',
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JobList extends StatelessWidget {
  const _JobList(
      {required this.jobs, required this.reload, required this.empty});

  final List<AssignmentModel> jobs;
  final Future<void> Function() reload;
  final String empty;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (jobs.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 48),
              child: Text(empty,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium),
            ),
          for (final j in jobs)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: JobCard(job: j, reload: reload),
            ),
        ],
      ),
    );
  }
}

class JobCard extends StatelessWidget {
  const JobCard({super.key, required this.job, required this.reload});

  final AssignmentModel job;
  final Future<void> Function() reload;

  Future<void> _respond(BuildContext context, bool accept) async {
    final api = context.services.assignments;
    final ok = accept
        ? await confirmAndRun(context,
            title: 'Accept request?',
            message:
                'You will visit ${job.patientName ?? 'the patient'} from ${Fmt.date(job.preferredDate) ?? '-'}.',
            action: () => api.accept(
                AssignmentResponseRequest(assignmentId: job.id)))
        : await showAppForm(
            context,
            title: 'Reject request',
            submitLabel: 'Reject',
            fields: const [
              FormFieldSpec('caretaker_remarks', 'Reason',
                  type: FieldType.multiline, required: true),
            ],
            onSubmit: (values, _) => api.reject(AssignmentResponseRequest(
                assignmentId: job.id,
                caretakerRemarks: values['caretaker_remarks']?.toString())),
          );
    // Reload also when accepting failed: someone else may have taken it.
    if (context.mounted) await reload();
    if (!ok) return;
  }

  static const workSteps = <(String, String)>[
    ('ON_THE_WAY', 'On the way'),
    ('REACHED', 'Reached patient'),
    ('IN_PROGRESS', 'Work in progress'),
    ('COMPLETED', 'Work completed'),
  ];

  Future<void> _workStatus(BuildContext context) async {
    final current = job.workStatus ?? 'NOT_STARTED';
    const order = ['NOT_STARTED', 'ON_THE_WAY', 'REACHED', 'IN_PROGRESS', 'COMPLETED'];
    final next = workSteps
        .where((w) => order.indexOf(w.$1) > order.indexOf(current))
        .toList();
    final api = context.services.team;
    final ok = await showAppForm(
      context,
      title: 'Update work status',
      submitLabel: 'Update',
      fields: [
        FormFieldSpec('work_status', 'Status',
            type: FieldType.dropdown,
            required: true,
            initial: next.isEmpty ? null : next.first.$1,
            options: [for (final w in next) Option(w.$1, w.$2)],
            helper: 'Work completed closes the job.'),
        FormFieldSpec('work_notes', 'Notes (what you did)',
            type: FieldType.multiline, initial: job.workNotes),
      ],
      onSubmit: (values, _) => api.updateWorkStatus(
          job.id, '${values['work_status']}',
          notes: values['work_notes']?.toString()),
    );
    if (ok && context.mounted) await reload();
  }

  Future<void> _open(BuildContext context, Uri uri) async {
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (!opened && context.mounted) {
      showMessage(context, 'Could not open this.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final j = job;
    Widget row(IconData icon, String? text) => text == null || text.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 16, color: AppColors.textMuted),
                const SizedBox(width: 8),
                Expanded(child: Text(text, style: t.bodyMedium)),
              ],
            ),
          );

    return SimpleCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 60,
                height: 60,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.tonal,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  (j.patientName ?? '?').trim().isEmpty
                      ? '?'
                      : j.patientName!.trim()[0].toUpperCase(),
                  style: t.headlineSmall?.copyWith(
                      color: AppColors.primary, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(j.patientName ?? 'Patient',
                        style: t.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    Text(j.serviceName ?? 'Request #${j.careRequestId}',
                        style: t.bodyMedium),
                    if (j.takenByOther)
                      Text('Accepted by another caretaker',
                          style: t.bodySmall),
                  ],
                ),
              ),
              if (j.takenByOther)
                const _Tag('Accepted', AppColors.textMuted)
              else
                StatusChip(j.status),
            ],
          ),
          row(Icons.healing_outlined, j.medicalCondition),
          row(
              Icons.event_outlined,
              '${Fmt.date(j.preferredDate) ?? '-'}'
              '${j.preferredTime == null ? '' : ' at ${Fmt.time(j.preferredTime)}'}'
              '${j.durationDays == null ? '' : ' - ${j.durationDays} day(s)'}'),
          row(Icons.location_on_outlined, j.visitAddress),
          row(Icons.call_outlined,
              j.customerName == null ? null : '${j.customerName}  ${j.customerPhone ?? ''}'),
          row(Icons.sticky_note_2_outlined,
              j.adminNotes == null ? null : 'Admin: ${j.adminNotes}'),
          if (j.status == 'ACCEPTED' || j.status == 'COMPLETED')
            row(Icons.timeline, 'Work: ${j.workStatusLabel ?? 'Not started'}'
                '${(j.workNotes ?? '').isEmpty ? '' : ' - ${j.workNotes}'}'),
          const SizedBox(height: 12),
          if (j.canRespond)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger),
                    onPressed: () => _respond(context, false),
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => _respond(context, true),
                    child: const Text('Accept'),
                  ),
                ),
              ],
            )
          else if (j.status == 'ACCEPTED')
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => _workStatus(context),
                  icon: const Icon(Icons.update, size: 18),
                  label: const Text('Work status'),
                ),
                FilledButton.icon(
                  onPressed: () => goTo(context, '/attendance'),
                  icon: const Icon(Icons.how_to_reg_outlined, size: 18),
                  label: const Text('Mark attendance'),
                ),
                if (j.visitAddress != null)
                  OutlinedButton.icon(
                    onPressed: () => _open(
                        context,
                        Uri.https('www.google.com', '/maps/search/',
                            {'api': '1', 'query': j.visitAddress!})),
                    icon: const Icon(Icons.directions_outlined, size: 18),
                    label: const Text('Directions'),
                  ),
                if ((j.customerPhone ?? '').isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () =>
                        _open(context, Uri(scheme: 'tel', path: j.customerPhone)),
                    icon: const Icon(Icons.call_outlined, size: 18),
                    label: const Text('Call'),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, this.color);

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.fieldFill,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: color)),
      );
}
