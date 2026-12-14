import 'package:flutter/material.dart';

import '../../models/request/service_tracking_requests.dart';
import '../../models/service_tracking/service_tracking_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/app_bars/section_header.dart';
import '../../widgets/cards/premium_card.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/app_form_caretaker.dart' as caretaker;
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import 'context_ext.dart';
import 'prompts.dart';

/// Needs an accepted assignment and an open check-in for today.
Future<bool> startServiceForm(BuildContext context, {int? assignmentId}) {
  final services = context.services;
  final fields = [
    FormFieldSpec(
      'assignment_id',
      'Accepted assignment',
      type: FieldType.dropdown,
      required: true,
      initial: assignmentId,
      loadOptions: context.lookup.acceptedAssignments,
      helper: context.isCaretaker ? null : 'Check in for today before starting.',
    ),
    const FormFieldSpec('start_location', 'Location'),
    const FormFieldSpec('notes', 'Notes', type: FieldType.multiline),
  ];
  final FormSubmit submit = (values, _) =>
      services.tracking.start(TrackingStartRequest.fromForm(values));
  if (context.isCaretaker) {
    return caretaker.showAppForm(
      context,
      title: 'Start Service',
      submitLabel: 'Start Service',
      serviceStartStyle: true,
      fields: fields,
      onSubmit: submit,
    );
  }
  return showAppForm(
    context,
    title: 'Start service',
    submitLabel: 'Start',
    fields: fields,
    onSubmit: submit,
  );
}

ResourceConfig<ServiceTrackingModel> trackingConfig(
    BuildContext context, {
      bool showStartAction = true,
    }) {
  final api = context.services.tracking;
  final isAdmin = context.isAdmin;
  final isCaretaker = context.isCaretaker;
  return ResourceConfig<ServiceTrackingModel>(
    title: 'Service Tracking',
    detailTitle: isCaretaker ? 'Service Details' : null,
    detailBuilder: isCaretaker
        ? (_, record) => _ServiceDetails(record: record)
        : null,
    icon: Icons.timeline,
    load: isAdmin ? api.all : api.mine,
    emptyMessage: 'No service records.',
    titleOf: (t) => isCaretaker
        ? Fmt.assignmentLabel(t.assignmentId)
        : 'Assignment',
    subtitleOf: (t) =>
    '${Fmt.date(t.serviceDate) ?? '-'}${isAdmin ? ' - ${t.caretakerEmail}' : ''}',
    statusOf: (t) => t.status,
    fields: [
      InfoField('Caretaker', (t) => t.caretakerEmail, column: isAdmin),
      InfoField('Service date', (t) => Fmt.date(t.serviceDate), column: true),
      InfoField('Started', (t) => Fmt.dateTime(t.startedAt), column: true),
      InfoField('Ended', (t) => Fmt.dateTime(t.endedAt), column: true),
      InfoField('Duration (min)', (t) => '${t.durationMinutes}', column: true),
      InfoField('Start location', (t) => t.startLocation),
      InfoField('End location', (t) => t.endLocation),
      InfoField('Notes', (t) => t.notes),
    ],
    actions: [
      if (!isAdmin)
        ItemAction(
          label: 'Complete service',
          icon: Icons.task_alt,
          visible: (t) => t.status == 'IN_PROGRESS',
          run: (context, t) => showAppForm(
            context,
            title: 'Complete service',
            submitLabel: 'Complete',
            fields: [
              const FormFieldSpec('end_location', 'Location'),
              FormFieldSpec('notes', 'Notes',
                  type: FieldType.multiline,
                  initial: t.notes,
                  helper:
                  'This also checks you out and completes the assignment.'),
            ],
            onSubmit: (values, _) => api.complete(
                TrackingCompleteRequest.fromForm(
                    <String, dynamic>{...values, 'tracking_id': t.id})),
          ),
        ),
      if (isAdmin) ...[
        ItemAction(
          label: 'Edit',
          icon: Icons.edit_outlined,
          run: (context, t) => showAppForm(
            context,
            title: 'Edit service record',
            fields: [
              FormFieldSpec('service_date', 'Service date',
                  type: FieldType.date, initial: t.serviceDate),
              FormFieldSpec('start_location', 'Start location',
                  initial: t.startLocation),
              FormFieldSpec('end_location', 'End location',
                  initial: t.endLocation),
              FormFieldSpec('notes', 'Notes',
                  type: FieldType.multiline, initial: t.notes),
            ],
            onSubmit: (values, _) => api.update(TrackingUpdateRequest.fromForm(
                <String, dynamic>{...values, 'tracking_id': t.id})),
          ),
        ),
        ItemAction(
          label: 'Cancel service',
          icon: Icons.cancel_outlined,
          danger: true,
          visible: (t) => t.status == 'IN_PROGRESS',
          run: (context, t) => showAppForm(
            context,
            title: 'Cancel service',
            submitLabel: 'Cancel service',
            fields: const [
              FormFieldSpec('notes', 'Reason',
                  type: FieldType.multiline,
                  helper:
                  'It cannot be started again until this record is deleted.'),
            ],
            onSubmit: (values, _) => api.cancel(TrackingCancelRequest.fromForm(
                <String, dynamic>{...values, 'tracking_id': t.id})),
          ),
        ),
        ItemAction(
          label: 'Delete',
          icon: Icons.delete_outline,
          danger: true,
          run: (context, t) => confirmAndRun(context,
              title: 'Delete',
              message: 'Permanently delete this service record?',
              danger: true,
              action: () => api.delete(t.id)),
        ),
      ],
    ],
    listActions: [
      if (!isAdmin && showStartAction)
        ListAction('Start service', Icons.play_arrow, startServiceForm),
    ],
    filters: [
      if (isAdmin) ...[
        choiceFilter('Status', Choices.trackingStatus, api.byStatus),
        dateFilter('Service date', api.byDate),
      ],
    ],
  );
}

class _ServiceDetails extends StatelessWidget {
  const _ServiceDetails({required this.record});

  final ServiceTrackingModel record;

  @override
  Widget build(BuildContext context) {
    final hasEnded = record.endedAt?.trim().isNotEmpty ?? false;
    final started = Fmt.text(Fmt.dateTime(record.startedAt));
    final ended = Fmt.text(Fmt.dateTime(record.endedAt));
    final statusColor = AppColors.status(record.status);
    final isCompleted = record.status == 'COMPLETED';
    final finishLabel = switch (record.status) {
      'COMPLETED' => 'Completed',
      'CANCELLED' => 'Cancelled',
      _ => hasEnded ? 'Ended' : 'Awaiting completion',
    };
    final date = Fmt.text(Fmt.date(record.serviceDate));
    final duration = '${record.durationMinutes} min';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ServiceSummary(
          record: record,
          date: date,
          duration: duration,
        ),
        const SizedBox(height: 8),
        const SectionHeader('Service Timeline', icon: Icons.timeline_rounded),
        PremiumCard(
          radius: 17,
          gradient: LinearGradient(
            colors: [
              const Color(0xFFF4F1F9),
              Colors.white,
              Color.lerp(Colors.white, statusColor, hasEnded ? .12 : .04)!,
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: _ServiceTimeline(
            started: started,
            ended: hasEnded ? ended : '—',
            finishLabel: finishLabel,
            finishColor: hasEnded ? statusColor : AppColors.neutral,
            finishIcon: isCompleted
                ? Icons.check_rounded
                : record.status == 'CANCELLED'
                ? Icons.close_rounded
                : Icons.schedule_rounded,
          ),
        ),
        const SizedBox(height: 8),
        const SectionHeader('Service Information', icon: Icons.layers_outlined),
        PremiumCard(
          radius: 17,
          padding: const EdgeInsets.all(8),
          gradient: const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFFF2ECF6), Color(0xFFFBF9FD), Colors.white],
          ),
          child: Column(
            children: [
              _ServiceInfoRow(
                icon: Icons.person_outline_rounded,
                label: 'Caretaker',
                value: Fmt.text(record.caretakerEmail),
              ),
              _ServiceInfoRow(
                icon: Icons.calendar_today_outlined,
                label: 'Service date',
                value: date,
              ),
              _ServiceInfoRow(
                icon: Icons.schedule_rounded,
                label: 'Start time',
                value: _localClock(record.startedAt),
                secondary: ('End time', _localClock(record.endedAt)),
              ),
              _ServiceInfoRow(
                icon: Icons.hourglass_bottom_rounded,
                label: 'Duration',
                value: duration,
              ),
              _ServiceInfoRow(
                icon: Icons.location_on_outlined,
                label: 'Start location',
                value: Fmt.text(record.startLocation),
                secondary: ('End location', Fmt.text(record.endLocation)),
              ),
              _ServiceInfoRow(
                icon: Icons.notes_rounded,
                label: 'Notes',
                value: (record.notes?.trim().isNotEmpty ?? false)
                    ? record.notes!
                    : 'No notes',
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _localClock(String? value) {
    final parsed = value == null ? null : DateTime.tryParse(value)?.toLocal();
    return parsed == null
        ? Fmt.text(value)
        : '${Fmt.two(parsed.hour)}:${Fmt.two(parsed.minute)}';
  }
}

class _ServiceTimeline extends StatelessWidget {
  const _ServiceTimeline({
    required this.started,
    required this.ended,
    required this.finishLabel,
    required this.finishColor,
    required this.finishIcon,
  });

  final String started;
  final String ended;
  final String finishLabel;
  final Color finishColor;
  final IconData finishIcon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    Widget caption(String label, String value) => Column(
      children: [
        Text(label, textAlign: TextAlign.center, style: theme.labelLarge),
        const SizedBox(height: 2),
        Text(value, textAlign: TextAlign.center, style: theme.bodySmall),
      ],
    );

    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            const FractionallySizedBox(
              widthFactor: .50,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF9880C0), Color(0xFFDECEE6), Color(0xFF9E8CBE)],
                  ),
                ),
                child: SizedBox(height: 2.5),
              ),
            ),
            Row(
              children: [
                const Expanded(
                  child: Center(
                    child: _ServiceGlyph(
                      icon: Icons.play_arrow_rounded,
                      color: AppColors.primary,
                      size: 36,
                      circular: true,
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: _ServiceGlyph(
                      icon: finishIcon,
                      color: finishColor,
                      size: 36,
                      circular: true,
                    ),
                  ),
                ),
              ],
            ),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: .45, end: 1.0),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 260),
              builder: (context, opacity, child) => Opacity(
                opacity: opacity,
                child: child,
              ),
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(0xFFF9F7FC),
                  shape: BoxShape.circle,
                ),
                child: Padding(
                  padding: EdgeInsets.all(2),
                  child: Icon(
                    Icons.double_arrow_rounded,
                    size: 21,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: caption('Started', started)),
            Expanded(child: caption(finishLabel, ended)),
          ],
        ),
      ],
    );
  }
}

class _ServiceGlyph extends StatelessWidget {
  const _ServiceGlyph({
    required this.icon,
    required this.color,
    required this.size,
    this.circular = false,
  });

  final IconData icon;
  final Color color;
  final double size;
  final bool circular;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(circular ? size / 2 : 10),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(color, Colors.white, .34)!, color],
        ),
        border: Border.all(color: const Color(0x66FFFFFF)),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: .23), blurRadius: 6, offset: const Offset(0, 3)),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: size * .58),
    );
  }
}

class _ServiceInfoRow extends StatelessWidget {
  const _ServiceInfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.secondary,
  });

  final IconData icon;
  final String label;
  final String value;
  final (String, String)? secondary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    Widget field(String label, String value) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.labelMedium),
        const SizedBox(height: 1),
        SelectableText(value, style: theme.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
      ],
    );
    final second = secondary;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Colors.white, Color(0xFFF7F4FA)]),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE9E3EE)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFF7F3F9), Color(0xFFE9E1F0)],
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: SizedBox.square(
              dimension: 32,
              child: Icon(icon, color: AppColors.primaryDark, size: 18),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: second == null
                ? field(label, value)
                : LayoutBuilder(
              builder: (context, constraints) {
                final largeText = MediaQuery.textScalerOf(context).scale(14) > 18;
                if (constraints.maxWidth < 180 || largeText) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      field(label, value),
                      const SizedBox(height: 5),
                      field(second.$1, second.$2),
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: field(label, value)),
                    Expanded(child: field(second.$1, second.$2)),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ServiceSummary extends StatelessWidget {
  const _ServiceSummary({
    required this.record,
    required this.date,
    required this.duration,
  });

  final ServiceTrackingModel record;
  final String date;
  final String duration;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final statusColor = AppColors.status(record.status);

    return PremiumCard(
      radius: 16,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomLeft,
                  end: Alignment.topRight,
                  colors: [AppColors.primaryDark, AppColors.primary],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(13, 11, 13, 11),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 6,
                  children: [
                    Text(
                      Fmt.assignmentLabel(record.assignmentId),
                      style: theme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    TonalPill(
                      Fmt.label(record.status),
                      dot: true,
                      background: Color.alphaBlend(
                        statusColor.withValues(alpha: .16),
                        Colors.white,
                      ),
                      foreground: Color.alphaBlend(
                        Colors.black.withValues(alpha: .22),
                        statusColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ColoredBox(
              color: const Color(0xFFF5F1F9),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(13, 8, 13, 9),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _SummaryMetric(label: 'Date', value: date)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SummaryMetric(label: 'Duration', value: duration),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.labelSmall?.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.bodyMedium?.copyWith(
            color: AppColors.text,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
