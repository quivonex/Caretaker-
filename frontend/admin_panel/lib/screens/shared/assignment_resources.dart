import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../models/assignments/assignment_model.dart';
import '../../models/care_requests/care_request_model.dart';
import '../../models/request/assignment_requests.dart';
import '../../models/request/notification_requests.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../utils/json.dart';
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

ResourceConfig<AssignmentModel> assignmentConfig(BuildContext context) {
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

  return ResourceConfig<AssignmentModel>(
    title: isCaretaker ? 'My Assignments' : 'Assignments',
    icon: Icons.badge_outlined,
    load: isAdmin ? api.all : api.mine,
    emptyMessage: 'No assignments yet.',
    titleOf: (a) {
      final text = [a.serviceName, a.patientName]
          .whereType<String>()
          .where((v) => v.isNotEmpty)
          .join(' - ');
      return text.isEmpty ? 'Care request #${a.careRequestId}' : text;
    },
    subtitleOf: (a) => isAdmin
        ? 'Caretaker: ${a.caretakerName ?? a.caretakerEmail}'
        : 'Assigned ${Fmt.dateTime(a.assignedAt)}',
    statusOf: (a) => a.status,
    fields: [
      InfoField('Caretaker', (a) => a.caretakerName ?? a.caretakerEmail,
          column: isAdmin),
      InfoField('Customer', (a) => a.customerName, column: isAdmin),
      InfoField('Request no.', (a) => '#${a.careRequestId}'),
      InfoField('Work status', (a) => Fmt.label(a.workStatus),
          column: isAdmin),
      InfoField('Admin notes', (a) => a.adminNotes, column: !isAdmin),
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
