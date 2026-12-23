import 'package:flutter/material.dart';

import '../../../models/care_requests/care_request_model.dart';
import '../../../models/team/team_models.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/helpers.dart';
import '../../../utils/schedule.dart';
import '../../../widgets/common/async_view.dart';
import '../../../widgets/common/status_chip.dart';
import '../../../widgets/dialogs/app_form.dart';
import '../../../widgets/dialogs/dialogs.dart';
import '../../../widgets/simple/simple_design.dart' show SimpleCard;
import '../../../widgets/text_fields/form_field_spec.dart';
import '../../shared/context_ext.dart';
<<<<<<< HEAD
=======
import '../../shared/assign_caretakers_sheet.dart';
>>>>>>> 1497d10 (updated code 231226)
import '../../shared/options.dart';
import 'common.dart';

class _Data {
  const _Data(this.requests, this.team);
  final List<CareRequestModel> requests;
  final List<TeamMember> team;
}

/// Caretaker admin: every customer request.
/// New -> Accept / Reject. The first admin who accepts gets it; other
/// admins see "Accepted by ..." with no buttons. Accepted requests are
/// then sent to one or more caretakers of the team.
class TeamRequestsScreen extends StatelessWidget {
  const TeamRequestsScreen({super.key});

  static const _closed = {'COMPLETED', 'CANCELLED', 'REJECTED'};

  @override
  Widget build(BuildContext context) {
    final s = context.services;
    return AsyncView<_Data>(
      load: () async {
        final r = await Future.wait<dynamic>([s.careRequests.all(), s.team.team()]);
        return _Data(r[0] as List<CareRequestModel>, r[1] as List<TeamMember>);
      },
      builder: (context, data, reload) {
        final all = data.requests;
        final tabs = <(String, List<CareRequestModel>)>[
          ('New', all.where((r) => !r.acceptedByOther && !r.acceptedByMe &&
              (r.status == 'PENDING' || r.status == 'REVIEWING')).toList()),
          ('Mine', all.where((r) => r.acceptedByMe && !_closed.contains(r.status)).toList()),
          ('Others', all.where((r) => r.acceptedByOther).toList()),
          ('Closed', all.where((r) => r.acceptedByMe && _closed.contains(r.status)).toList()),
        ];
        return DefaultTabController(
          length: tabs.length,
          child: Column(
            children: [
              Material(
                color: AppColors.surface,
                child: TabBar(
                  // Scrolls so "Others (3)" and "Closed (5)" are not cut.
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  tabs: [
                    for (final t in tabs) Tab(text: '${t.$1} (${t.$2.length})'),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    for (final t in tabs)
                      RefreshIndicator(
                        onRefresh: reload,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          children: [
                            if (t.$2.isEmpty) const EmptyNote('No requests here.'),
                            for (final r in t.$2)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _RequestCard(
                                    request: r, team: data.team, reload: reload),
                              ),
                          ],
                        ),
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

class _RequestCard extends StatelessWidget {
  const _RequestCard(
      {required this.request, required this.team, required this.reload});

  final CareRequestModel request;
  final List<TeamMember> team;
  final Future<void> Function() reload;

  Future<void> _accept(BuildContext context) async {
    final api = context.services.team;
    await confirmAndRun(context,
        title: 'Accept request?',
        message: 'You will handle the request for ${request.patientName}. '
            'Then send it to a caretaker of your team.',
        action: () => api.acceptRequest(request.id));
    if (context.mounted) await reload();
  }

  Future<void> _reject(BuildContext context) async {
    final api = context.services.team;
    final ok = await showAppForm(
      context,
      title: 'Reject request',
      submitLabel: 'Reject',
      fields: const [
        FormFieldSpec('reason', 'Reason (the customer sees it)',
            type: FieldType.multiline, required: true),
      ],
      onSubmit: (v, _) => api.rejectRequest(request.id, '${v['reason']}'),
    );
    if (ok && context.mounted) await reload();
  }

  Future<void> _send(BuildContext context) async {
    final ok = await showAssignCaretakersSheet(context, requestId: request.id);
    if (ok && context.mounted) await reload();
  }

  @override
  Widget build(BuildContext context) {
    final r = request;
    final t = Theme.of(context).textTheme;
    final isNew = !r.acceptedByOther &&
        !r.acceptedByMe &&
        (r.status == 'PENDING' || r.status == 'REVIEWING');
    // More caretakers can be added until one of them accepts.
    final taken = r.caretakers.any(
        (c) => const ['ACCEPTED', 'COMPLETED'].contains(c['status']));
    final waiting = r.caretakers.any((c) => c['status'] == 'ASSIGNED');
    final canSend = r.acceptedByMe &&
        (r.status == 'APPROVED' || r.status == 'ASSIGNED') &&
        !taken;
    final past = pastDateTimeError(r.preferredDate, r.timeFrom ?? r.preferredTime);

    return SimpleCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(r.serviceName, style: t.titleMedium),
              ),
              if (r.acceptedByOther)
                const Tag('Accepted')
              else
                StatusChip(r.status),
            ],
          ),
          if (r.acceptedByOther)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('Accepted by ${r.handledByName ?? 'another admin'}',
                  style: t.bodySmall),
            ),
          InfoLine(Icons.person_outline, [
            'Patient: ${r.patientName}',
            if (r.patientGender != null) genderLabel(r.patientGender),
            if (r.patientAge != null) '${r.patientAge} yrs',
            if ((r.doctorName ?? '').isNotEmpty) 'Dr. ${r.doctorName}',
          ].join(' - ')),
          if (r.careBasis != null || r.careLocation != null)
            InfoLine(Icons.event_repeat_outlined, [
              if (r.careBasis != null) careBasisLabel(r.careBasis),
              if (r.careLocation == 'CENTER')
                'At center${r.careCenterName == null ? '' : ' (${r.careCenterName})'}'
              else if (r.careLocation != null)
                careLocationLabel(r.careLocation),
              if (r.timeFrom != null)
                '${Fmt.time(r.timeFrom)} to ${Fmt.time(r.timeTo) ?? '-'}',
            ].join(' - ')),
<<<<<<< HEAD
          if (r.mealsBy != null || r.accommodationBy != null)
            InfoLine(Icons.restaurant_outlined,
                'Food: ${providedByLabel(r.mealsBy)} - Stay: ${providedByLabel(r.accommodationBy)}'),
=======
>>>>>>> 1497d10 (updated code 231226)
          InfoLine(Icons.healing_outlined, r.medicalCondition),
          InfoLine(
              Icons.event_outlined,
              '${Fmt.date(r.preferredDate) ?? '-'}'
              '${r.preferredTime == null ? '' : ' at ${Fmt.time(r.preferredTime)}'}'
              ' - ${r.durationDays} day(s) - ${Fmt.money(r.estimatedAmount) ?? ''}'
              '${r.paymentStatus == null ? '' : ' - ${paymentStatusLabel(r.paymentStatus)}'}'),
          InfoLine(Icons.location_on_outlined, r.addressDetails),
          InfoLine(Icons.call_outlined,
              '${r.customerName ?? r.customerEmail}  ${r.customerPhone ?? ''}'),
          if (r.caretakers.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final c in r.caretakers)
                  Tag('${c['caretaker_name']}: ${Fmt.label('${c['status']}')}'
                      '${c['status'] == 'ACCEPTED' ? ' - ${Fmt.label('${c['work_status']}')}' : ''}'
                      '${c['customer_decision'] == 'ACCEPTED' ? ' - customer OK' : c['customer_decision'] == 'REJECTED' ? ' - customer rejected' : ''}'),
              ],
            ),
          ],
          if (isNew) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                    onPressed: () => _reject(context),
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => _accept(context),
                    child: const Text('Accept'),
                  ),
                ),
              ],
            ),
          ] else if (canSend) ...[
            if (waiting) ...[
              const SizedBox(height: 10),
              Text('Assigned. Waiting for a caretaker to accept.',
                  style: t.bodySmall?.copyWith(color: AppColors.primaryDark)),
            ],
            if (past != null) ...[
              const SizedBox(height: 10),
              Text('$past Ask the customer to change the date.',
                  style: t.bodySmall?.copyWith(color: AppColors.danger)),
            ],
            const SizedBox(height: 12),
            FilledButton.icon(
              // No assigning for a date / time that has already gone.
              onPressed: past != null ? null : () => _send(context),
              icon: const Icon(Icons.group_add_outlined, size: 18),
              label: Text(r.caretakers.isEmpty
                  ? 'Assign caretakers'
                  : 'Assign more caretakers'),
            ),
          ] else if (waiting) ...[
            const SizedBox(height: 10),
            Text('Assigned. Waiting for the caretaker to accept.',
                style: t.bodySmall?.copyWith(color: AppColors.primaryDark)),
          ],
        ],
      ),
    );
  }
}
