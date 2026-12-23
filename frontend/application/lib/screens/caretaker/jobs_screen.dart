import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/assignments/assignment_model.dart';
import '../../models/request/assignment_requests.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/navigation/nav_item.dart';
import '../../widgets/simple/showcase_dashboard.dart' show NavigateCallRow;
import '../../widgets/simple/motion.dart';
import '../../widgets/simple/simple_design.dart' show IconTile, SimpleCard;
import '../../widgets/text_fields/form_field_spec.dart';
import '../shared/context_ext.dart';
import '../shared/daily_attendance.dart';
import '../shared/options.dart';

/// Caretaker: requests the admin assigned. New ones have Accept / Reject.
/// When another caretaker accepted the same request first it shows
/// "Accepted by another caretaker" and the buttons are hidden.
class CaretakerJobsScreen extends StatefulWidget {
  const CaretakerJobsScreen({super.key});

  @override
  State<CaretakerJobsScreen> createState() => _CaretakerJobsScreenState();
}

class _CaretakerJobsScreenState extends State<CaretakerJobsScreen> {
  static const _tabs = <(String, Set<String>)>[
    ('New', {'ASSIGNED'}),
    ('Accepted', {'ACCEPTED'}),
    ('Completed', {'COMPLETED'}),
    ('Other', {'TAKEN', 'REJECTED', 'CANCELLED', 'CUSTOMER_REJECTED'}),
  ];

  /// Filters: search text, care basis and place.
  String _query = '';
  String? _basis;
  String? _place;

  bool _matches(AssignmentModel j) {
    if (_basis != null && (j.careBasis ?? 'DAILY') != _basis) return false;
    if (_place != null && (j.careLocation ?? 'HOME') != _place) return false;
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return [
      j.patientName,
      j.serviceName,
      j.visitAddress,
      j.medicalCondition,
      j.customerName,
    ].any((v) => (v ?? '').toLowerCase().contains(q));
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 6),
        child: FilterChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => onTap(),
          visualDensity: VisualDensity.compact,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final api = context.services.assignments;
    return AsyncView<List<AssignmentModel>>(
      load: api.mine,
      builder: (context, all, reload) {
        final jobs = all.where(_matches).toList();
        return DefaultTabController(
          length: _tabs.length,
          child: Column(
            children: [
              Material(
                color: AppColors.surface,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                      child: TextField(
                        decoration: const InputDecoration(
                          isDense: true,
                          prefixIcon: Icon(Icons.search_rounded),
                          hintText: 'Search patient, service, area',
                        ),
                        onChanged: (v) => setState(() => _query = v),
                      ),
                    ),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(children: [
                        for (final o in careBasisOptions)
                          _chip(careBasisLabel('${o.value}'),
                              _basis == o.value,
                              () => setState(() => _basis =
                                  _basis == o.value ? null : '${o.value}')),
                        _chip('At home', _place == 'HOME',
                            () => setState(() =>
                                _place = _place == 'HOME' ? null : 'HOME')),
                        _chip('At center', _place == 'CENTER',
                            () => setState(() =>
                                _place = _place == 'CENTER' ? null : 'CENTER')),
                      ]),
                    ),
                    TabBar(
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
        );
      },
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

  Future<void> _respond(BuildContext context, bool accept) =>
      respond(context, job, accept, reload);

  /// Accept (with a confirm) or reject (with a reason) a new job.
  static Future<void> respond(BuildContext context, AssignmentModel job,
      bool accept, Future<void> Function() reload) async {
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

  /// Opens Google Maps with directions to [address].
  static Future<void> navigate(BuildContext context, String address) =>
      openUri(context,
          Uri.https('www.google.com', '/maps/search/',
              {'api': '1', 'query': address}));

  /// Opens the phone dialer.
  static Future<void> call(BuildContext context, String phone) =>
      openUri(context, Uri(scheme: 'tel', path: phone));

  static Future<void> openUri(BuildContext context, Uri uri) async {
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
    Widget labelled(String label, String? value) =>
        value == null || value.isEmpty
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: IconTile(_jobIcons[label]?.$1 ?? iconForLabel(label),
                          size: 24,
                          color: _jobIcons[label]?.$2 ?? Accents.forText(label)),
                    ),
                    Expanded(child: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text.rich(
                  TextSpan(children: [
                    TextSpan(
                        text: '$label ',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    TextSpan(text: value),
                  ]),
                  style: t.bodyMedium?.copyWith(color: AppColors.text),
                ),
                    )),
                  ],
                ),
              );
    final time = [
      Fmt.date(j.preferredDate),
      if (j.timeFrom != null)
        '${Fmt.time(j.timeFrom)} to ${Fmt.time(j.timeTo) ?? '-'}'
      else if (j.preferredTime != null)
        Fmt.time(j.preferredTime),
    ].whereType<String>().join(', ');
    final patientInfo = [
      if (j.patientGender != null) genderLabel(j.patientGender),
      if (j.patientAge != null) '${j.patientAge} yrs',
    ].join(', ');
    final contact = j.contactVisible;
    final open = !const {'COMPLETED', 'REJECTED', 'CANCELLED'}
        .contains(j.status);

    return SimpleCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              IconTile(Icons.personal_injury_outlined,
                  size: 38, color: AppColors.status(j.status)),
              const SizedBox(width: 10),
              Expanded(
                child: Text.rich(
                  TextSpan(children: [
                    const TextSpan(text: 'Patient '),
                    TextSpan(text: j.patientName ?? '-'),
                  ]),
                  style: t.titleMedium?.copyWith(
                      color: AppColors.text, fontWeight: FontWeight.w500),
                ),
              ),
              const SizedBox(width: 8),
              if (j.takenByOther)
                const _Tag('Taken', AppColors.textMuted)
              else
                _StatusTag(j.status),
            ],
          ),
          if (j.takenByOther)
            Text('Accepted by another caretaker', style: t.bodySmall),
          labelled('Service', j.serviceName),
          labelled('Patient:', patientInfo.isEmpty ? null : patientInfo),
          labelled('Basis:', j.careBasis == null
              ? null
              : '${careBasisLabel(j.careBasis)}'
                  '${j.isLongTerm ? ' - daily attendance needed' : ''}'),
          labelled('Place:', j.careLocation == null
              ? null
              : j.careLocation == 'CENTER'
                  ? 'Caretaker center${j.careCenterName == null ? '' : ' - ${j.careCenterName}'}'
                  : careLocationLabel(j.careLocation)),
          labelled('Time:', time.isEmpty ? null : time),
          labelled('Duration:',
              j.durationDays == null ? null : '${j.durationDays} day(s)'),
          labelled('Address:', j.visitAddress),
          labelled('Condition:', j.medicalCondition),
          labelled('Family:', j.customerName),
          labelled('Contact:', (j.customerPhone ?? '').isEmpty
              ? null
              : contact
                  ? j.customerPhone
                  : '${Fmt.phone(j.customerPhone, visible: false)} '
                      '(shown after you accept)'),
<<<<<<< HEAD
          labelled('Food by:',
              j.mealsBy == null ? null : providedByLabel(j.mealsBy)),
          labelled('Stay by:', j.accommodationBy == null
              ? null
              : providedByLabel(j.accommodationBy)),
=======
>>>>>>> 1497d10 (updated code 231226)
          labelled('Admin note:', j.adminNotes),
          if (j.status == 'ACCEPTED' || j.status == 'COMPLETED')
            labelled('Work:',
                '${j.workStatusLabel ?? 'Not started'}'
                '${(j.workNotes ?? '').isEmpty ? '' : ' - ${j.workNotes}'}'),
          if (open && !j.takenByOther &&
              (j.visitAddress != null || (j.customerPhone ?? '').isNotEmpty)) ...[
            const SizedBox(height: 12),
            NavigateCallRow(
              // Navigate only after the caretaker accepted the job.
              onNavigate: j.visitAddress == null || j.status != 'ACCEPTED'
                  ? null
                  : () => navigate(context, j.visitAddress!),
              onCall: (j.customerPhone ?? '').isEmpty || !contact
                  ? null
                  : () => call(context, j.customerPhone!),
            ),
          ],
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
                  label: Text(j.isLongTerm
                      ? "Mark today's attendance"
                      : 'Mark attendance'),
                ),
                if (j.isLongTerm)
                  OutlinedButton.icon(
                    onPressed: () => showDailyAttendance(context, j),
                    icon: const Icon(Icons.calendar_month_outlined, size: 18),
                    label: const Text('Daily attendance'),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

final _jobIcons = <String, (IconData, Color)>{
  'Service': (Icons.volunteer_activism_outlined, Accents.teal),
  'Time:': (Icons.schedule_rounded, Accents.blue),
  'Duration:': (Icons.timer_outlined, Accents.violet),
  'Address:': (Icons.place_outlined, Accents.pink),
  'Condition:': (Icons.healing_outlined, Accents.red),
  'Family:': (Icons.family_restroom_rounded, Accents.orange),
  'Admin note:': (Icons.sticky_note_2_outlined, Accents.amber),
  'Work:': (Icons.task_alt_rounded, Accents.green),
  'Patient:': (Icons.person_outline_rounded, Accents.teal),
  'Basis:': (Icons.event_repeat_rounded, Accents.blue),
  'Place:': (Icons.home_work_outlined, Accents.violet),
  'Contact:': (Icons.call_outlined, Accents.green),
<<<<<<< HEAD
  'Food by:': (Icons.restaurant_outlined, Accents.orange),
  'Stay by:': (Icons.bed_outlined, Accents.pink),
=======
>>>>>>> 1497d10 (updated code 231226)
};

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

/// Filled status pill of the design: Accepted (green, tick), New / Pending
/// (orange, calendar).
class _StatusTag extends StatelessWidget {
  const _StatusTag(this.status);
  final String status;

  @override
  Widget build(BuildContext context) {
    final (label, color, icon) = switch (status) {
      'ASSIGNED' => ('New', AppColors.warning, Icons.event_outlined),
      'ACCEPTED' => ('Accepted', AppColors.success, Icons.check_circle),
      'COMPLETED' => ('Completed', AppColors.primaryDark, Icons.task_alt),
      'REJECTED' => ('Rejected', AppColors.danger, Icons.cancel_outlined),
      _ => (Fmt.label(status), AppColors.warning, Icons.event_outlined),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 3, 6, 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500)),
          const SizedBox(width: 4),
          Icon(icon, size: 15, color: Colors.white),
        ],
      ),
    );
  }
}
