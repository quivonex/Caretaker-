import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../models/assignments/assignment_model.dart';
import '../../models/care_requests/care_request_model.dart';
import '../../models/request/assignment_requests.dart';
import '../../models/request/notification_requests.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../utils/json.dart';
import '../../widgets/app_bars/section_header.dart';
import '../../widgets/cards/premium_card.dart';
import '../../widgets/common/icon_badge.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_detail.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import 'attendance_resources.dart';
import 'care_request_resources.dart';
import 'context_ext.dart';
import 'prompts.dart';
import 'tracking_resources.dart';

ResourceConfig<AssignmentModel> assignmentConfig(
    BuildContext context, {
      Loader<AssignmentModel>? load,
    }) {
  final services = context.services;
  final api = services.assignments;
  final lookup = context.lookup;
  final isAdmin = context.isAdmin;
  final isCaretaker = context.isCaretaker;

  Future<bool> respond(BuildContext context, AssignmentModel a, bool accept) =>
      showAppForm(
        context,
        title: accept ? 'Accept assignment' : 'Reject assignment',
        submitLabel: accept ? 'Accept' : 'Reject',
        fields: const [
          FormFieldSpec('caretaker_remarks', 'Remarks',
              type: FieldType.multiline),
        ],
        onSubmit: (values, _) {
          final request = AssignmentResponseRequest.fromForm(
              <String, dynamic>{...values, 'assignment_id': a.id});
          return accept ? api.accept(request) : api.reject(request);
        },
      );

  Future<bool> openRequest(BuildContext context, AssignmentModel a) async {
    final CareRequestModel request;
    try {
      request = await services.careRequests.detail(a.careRequestId);
    } on ApiException catch (error) {
      if (context.mounted) showMessage(context, error.message, error: true);
      return false;
    }
    if (!context.mounted) return false;
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (inner) => ResourceDetailScreen<CareRequestModel>(
            config: careRequestConfig(inner), item: request),
      ),
    );
    return changed == true;
  }

  String titleOf(AssignmentModel assignment) => isCaretaker
      ? 'Care request'
      : 'Care request';

  return ResourceConfig<AssignmentModel>(
    title: isCaretaker ? 'My Assignments' : 'Assignments',
    icon: Icons.badge_outlined,
    load: load ?? (isAdmin ? api.all : api.mine),
    emptyMessage: 'No assignments yet.',
    titleOf: titleOf,
    detailBuilder: isCaretaker
        ? (_, assignment) => _AssignmentDetailBody(
      assignment: assignment,
      title: titleOf(assignment),
    )
        : null,
    subtitleOf: (a) => isAdmin
        ? a.caretakerEmail
        : 'Assigned ${Fmt.dateTime(a.assignedAt)}',
    statusOf: (a) => a.status,
    fields: [
      InfoField('Caretaker', (a) => a.caretakerEmail, column: isAdmin),
      InfoField('Admin notes', (a) => a.adminNotes, column: true),
      InfoField('Caretaker remarks', (a) => a.caretakerRemarks),
      InfoField('Assigned', (a) => Fmt.dateTime(a.assignedAt), column: true),
      InfoField('Responded', (a) => Fmt.dateTime(a.respondedAt)),
    ],
    actions: [
      if (isCaretaker) ...[
        ItemAction(
          label: 'Accept',
          icon: Icons.check_circle_outline,
          visible: (a) => a.status == 'ASSIGNED',
          run: (context, a) => respond(context, a, true),
        ),
        ItemAction(
          label: 'Reject',
          icon: Icons.block,
          danger: true,
          visible: (a) => a.status == 'ASSIGNED',
          run: (context, a) => respond(context, a, false),
        ),
        ItemAction(
          label: 'Check in',
          icon: Icons.login,
          visible: (a) => a.status == 'ACCEPTED',
          run: (context, a) => checkInForm(context, assignmentId: a.id),
        ),
        ItemAction(
          label: 'Start service',
          icon: Icons.play_circle_outline,
          visible: (a) => a.status == 'ACCEPTED',
          run: (context, a) => startServiceForm(context, assignmentId: a.id),
        ),
      ],
      if (isAdmin) ...[
        ItemAction(
          label: 'View care request',
          icon: Icons.assignment_outlined,
          run: openRequest,
        ),
        ItemAction(
          label: 'Edit',
          icon: Icons.edit_outlined,
          run: (context, a) => showAppForm(
            context,
            title: 'Edit assignment',
            fields: [
              if (a.status == 'ASSIGNED')
                FormFieldSpec('caretaker', 'Caretaker',
                    type: FieldType.dropdown,
                    required: true,
                    initial: a.caretaker,
                    loadOptions: lookup.caretakerUsers),
              FormFieldSpec('admin_notes', 'Admin notes',
                  type: FieldType.multiline, initial: a.adminNotes),
            ],
            onSubmit: (values, _) => api.update(
                AssignmentUpdateRequest.fromForm(
                    <String, dynamic>{...values, 'assignment_id': a.id})),
          ),
        ),
        ItemAction(
          label: 'Ask customer to rate',
          icon: Icons.star_outline,
          visible: (a) => a.status == 'COMPLETED',
          run: (context, a) => confirmAndRun(
            context,
            title: 'Send rating request',
            message: 'Send the customer a notification to rate this service?',
            action: () async {
              final request =
              await services.careRequests.detail(a.careRequestId);
              return services.notifications.sendTo(NotificationSendRequest(
                recipientId: request.customer,
                title: 'Rate your service',
                message:
                'Your ${request.serviceName} service is complete. Please rate it.',
                notificationType: 'RATING',
                referenceId: a.id,
              ));
            },
          ),
        ),
        ItemAction(
          label: 'Delete',
          icon: Icons.delete_outline,
          danger: true,
          visible: (a) => a.status != 'ACCEPTED',
          run: (context, a) => confirmAndRun(context,
              title: 'Delete',
              message: 'Delete this assignment?',
              danger: true,
              action: () => api.delete(a.id)),
        ),
      ],
    ],
    listActions: [
      if (isAdmin)
        ListAction(
          'New assignment',
          Icons.add,
              (context) => showAppForm(
            context,
            title: 'New assignment',
            submitLabel: 'Assign',
            fields: [
              FormFieldSpec('care_request', 'Approved care request',
                  type: FieldType.dropdown,
                  required: true,
                  loadOptions: lookup.approvedRequests),
              FormFieldSpec('caretaker', 'Caretaker',
                  type: FieldType.dropdown,
                  required: true,
                  loadOptions: lookup.caretakerUsers),
              const FormFieldSpec('admin_notes', 'Admin notes',
                  type: FieldType.multiline),
            ],
            onSubmit: (values, _) =>
                api.create(AssignmentCreateRequest.fromForm(values)),
          ),
        ),
    ],
    filters: [
      if (isAdmin) ...[
        choiceFilter('Status', Choices.assignmentStatus, api.byStatus),
        valueFilter(
          'Caretaker',
          FormFieldSpec('caretaker', 'Caretaker',
              type: FieldType.dropdown,
              required: true,
              loadOptions: lookup.caretakerUsers),
              (value) => api.byCaretaker(asInt(value)),
        ),
      ],
    ],
  );
}

class _AssignmentDetailBody extends StatelessWidget {
  const _AssignmentDetailBody({required this.assignment, required this.title});

  final AssignmentModel assignment;
  final String title;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final assignedAt = DateTime.tryParse(assignment.assignedAt)?.toLocal();
    final date = Fmt.text(
      assignedAt == null
          ? assignment.assignedAt
          : Fmt.date(assignedAt.toIso8601String()),
    );
    final time = assignedAt == null
        ? '-'
        : '${Fmt.two(assignedAt.hour)}:${Fmt.two(assignedAt.minute)}';
    final completed = assignment.status == 'COMPLETED';
    final statusColor = AppColors.status(assignment.status);
    final rows = [
      (
      Icons.person_outline_rounded,
      'Caretaker',
      Fmt.text(assignment.caretakerEmail),
      ),
      (
      Icons.assignment_outlined,
      'Admin notes',
      Fmt.text(assignment.adminNotes),
      ),
      (
      Icons.chat_bubble_outline_rounded,
      'Caretaker remarks',
      Fmt.text(assignment.caretakerRemarks),
      ),
      (
      Icons.schedule_rounded,
      'Responded',
      Fmt.text(Fmt.dateTime(assignment.respondedAt)),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.all(Radius.circular(20)),
            boxShadow: AppColors.heroShadow,
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: const BorderRadius.all(Radius.circular(20)),
            border: Border.all(color: const Color(0xFF836CA7)),
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.all(Radius.circular(20)),
            child: Stack(
              children: [
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF69528A),
                          Color(0xFF8D76AF),
                          Color(0xFFA792C1),
                        ],
                        stops: [0, 0.60, 1],
                      ),
                    ),
                  ),
                ),
                const PositionedDirectional(
                  end: -42,
                  bottom: -98,
                  child: SizedBox.square(
                    dimension: 220,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Color(0x22FFFFFF),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
                const PositionedDirectional(
                  start: -60,
                  top: -122,
                  child: SizedBox.square(
                    dimension: 216,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Color(0x18FFFFFF),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          const IconBadge(
                            Icons.assignment_turned_in_outlined,
                            color: AppColors.primary,
                            size: 58,
                          ),
                          if (completed)
                            const PositionedDirectional(
                              end: -4,
                              bottom: -4,
                              child: CircleAvatar(
                                radius: 11,
                                backgroundColor: AppColors.success,
                                child: Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 12),
                      const SizedBox(
                        height: 52,
                        child: VerticalDivider(
                          width: 12,
                          thickness: 1,
                          color: Color(0x66FFFFFF),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: textTheme.titleLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TonalPill(
                              Fmt.label(assignment.status),
                              icon: completed
                                  ? Icons.check_circle_rounded
                                  : Icons.flag_outlined,
                              background: completed
                                  ? AppColors.successBg
                                  : Colors.white,
                              foreground: statusColor,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.white, Color(0xFFF3F0F7)],
            ),
            borderRadius: const BorderRadius.all(Radius.circular(18)),
            border: Border.all(color: const Color(0xFFCEC5DC)),
            boxShadow: AppColors.cardShadow,
          ),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: _field(
                  context,
                  Icons.event_available_outlined,
                  'Assigned',
                  date,
                ),
              ),
              const SizedBox(
                height: 30,
                child: VerticalDivider(
                  width: 14,
                  thickness: 1,
                  color: const Color(0xFFBFE2DD),
                ),
              ),
              Expanded(
                flex: 2,
                child: _field(context, Icons.schedule_rounded, 'Time', time),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        const SectionHeader('Details', icon: Icons.bookmark_rounded),
        PremiumCard(
          radius: 18,
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var index = 0; index < rows.length; index++) ...[
                if (index > 0) const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFF7FCFB), Color(0xFFF2EEF6)],
                    ),
                    borderRadius: const BorderRadius.all(Radius.circular(12)),
                    border: Border.all(color: const Color(0xFFC5B5D6)),
                  ),
                  child: _field(
                    context,
                    rows[index].$1,
                    rows[index].$2,
                    rows[index].$3,
                    selectable: true,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _field(
      BuildContext context,
      IconData icon,
      String label,
      String value, {
        bool selectable = false,
      }) {
    final theme = Theme.of(context).textTheme;
    final valueStyle = theme.bodyMedium?.copyWith(
      color: AppColors.text,
      fontWeight: FontWeight.w700,
    );
    return Row(
      children: [
        IconBadge(icon, color: AppColors.primary, size: 36),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.labelMedium?.copyWith(color: AppColors.textMuted),
              ),
              const SizedBox(height: 2),
              if (selectable)
                SelectableText(tr(value), style: valueStyle)
              else
                Text(value, style: valueStyle),
            ],
          ),
        ),
      ],
    );
  }
}
