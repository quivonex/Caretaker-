import 'package:flutter/material.dart';

import '../../models/request/service_tracking_requests.dart';
import '../../models/service_tracking/service_tracking_model.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import 'context_ext.dart';
import 'prompts.dart';

/// Needs an accepted assignment and an open check-in for today.
Future<bool> startServiceForm(BuildContext context, {int? assignmentId}) {
  final services = context.services;
  return showAppForm(
    context,
    title: 'Start service',
    submitLabel: 'Start',
    fields: [
      FormFieldSpec('assignment_id', 'Accepted assignment',
          type: FieldType.dropdown,
          required: true,
          initial: assignmentId,
          loadOptions: context.lookup.acceptedAssignments,
          helper: 'Check in for today before starting.'),
      const FormFieldSpec('start_location', 'Location'),
      const FormFieldSpec('notes', 'Notes', type: FieldType.multiline),
    ],
    onSubmit: (values, _) =>
        services.tracking.start(TrackingStartRequest.fromForm(values)),
  );
}

ResourceConfig<ServiceTrackingModel> trackingConfig(BuildContext context) {
  final api = context.services.tracking;
  final isAdmin = context.isAdmin;
  return ResourceConfig<ServiceTrackingModel>(
    title: 'Service Tracking',
    icon: Icons.timeline,
    load: isAdmin ? api.all : api.mine,
    emptyMessage: 'No service records.',
    titleOf: (t) => 'Assignment',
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
      if (!isAdmin)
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
