import 'package:flutter/material.dart';

import '../../models/complaints/complaint_model.dart';
import '../../models/request/complaint_requests.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import 'context_ext.dart';
import 'notification_resources.dart';
import 'options.dart';
import 'prompts.dart';

ResourceConfig<ComplaintModel> complaintConfig(BuildContext context) {
  final api = context.services.complaints;
  final lookup = context.lookup;
  final isAdmin = context.isAdmin;
  final isSuper = context.isSuperAdmin;
  final myId = context.currentUser?.id;
  return ResourceConfig<ComplaintModel>(
    title: 'Complaints',
    icon: Icons.report_problem_outlined,
    load: isAdmin ? api.all : api.mine,
    emptyMessage: 'No complaints.',
    titleOf: (c) => c.subject,
    subtitleOf: (c) =>
        '${c.complaintNumber} - ${Fmt.label(c.priority)} priority',
    statusOf: (c) => c.status,
    fields: [
      InfoField('Number', (c) => c.complaintNumber, column: true),
      InfoField('Customer', (c) => c.customerEmail, column: isAdmin),
      InfoField('Caretaker', (c) => c.caretakerEmail),
      InfoField('Category', (c) => Fmt.label(c.category), column: true),
      InfoField('Priority', (c) => Fmt.label(c.priority), column: true),
      InfoField('Description', (c) => c.description),
      InfoField('Handled by', (c) => c.assignedToEmail, column: isAdmin),
      InfoField('Resolution', (c) => c.resolutionNotes),
      InfoField('Resolved', (c) => Fmt.dateTime(c.resolvedAt)),
      InfoField('Created', (c) => Fmt.dateTime(c.createdAt), column: true),
    ],
    actions: [
      if (!isAdmin)
        ItemAction(
          label: 'Edit',
          icon: Icons.edit_outlined,
          visible: (c) => c.status == 'OPEN' || c.status == 'REJECTED',
          run: (context, c) => showAppForm(
            context,
            title: 'Edit complaint',
            fields: [
              FormFieldSpec('subject', 'Subject',
                  required: true, initial: c.subject),
              FormFieldSpec('description', 'Description',
                  type: FieldType.multiline,
                  required: true,
                  initial: c.description),
            ],
            onSubmit: (values, _) => api.update(
                ComplaintUpdateRequest.fromForm(
                    <String, dynamic>{...values, 'complaint_id': c.id})),
          ),
        ),
      if (isAdmin) ...[
        if (isSuper)
          ItemAction(
            label: 'Assign',
            icon: Icons.person_add_alt,
            run: (context, c) => showAppForm(
              context,
              title: 'Assign complaint',
              submitLabel: 'Assign',
              fields: [
                FormFieldSpec('assigned_to', 'Administrator',
                    type: FieldType.dropdown,
                    required: true,
                    loadOptions: lookup.administratorUsers),
              ],
              onSubmit: (values, _) => api.assign(
                  ComplaintAssignRequest.fromForm(
                      <String, dynamic>{...values, 'complaint_id': c.id})),
            ),
          )
        else if (myId != null)
          ItemAction(
            label: 'Assign to me',
            icon: Icons.person_add_alt,
            visible: (c) => c.assignedTo != myId,
            run: (context, c) => runAction(
                context,
                () => api.assign(ComplaintAssignRequest(
                    complaintId: c.id, assignedTo: myId))),
          ),
        ItemAction(
          label: 'Update status',
          icon: Icons.swap_horiz,
          run: (context, c) => showAppForm(
            context,
            title: 'Update status',
            fields: [
              FormFieldSpec('status', 'Status',
                  type: FieldType.dropdown,
                  required: true,
                  initial: c.status,
                  options: choiceOptions(Choices.complaintStatus)),
              FormFieldSpec('resolution_notes', 'Resolution notes',
                  type: FieldType.multiline, initial: c.resolutionNotes),
            ],
            onSubmit: (values, _) => api.updateStatus(
                ComplaintStatusRequest.fromForm(
                    <String, dynamic>{...values, 'complaint_id': c.id})),
          ),
        ),
        ItemAction(
          label: 'Notify customer',
          icon: Icons.send_outlined,
          run: (context, c) =>
              sendNotificationForm(context, recipientId: c.customer),
        ),
      ],
      ItemAction(
        label: 'Delete',
        icon: Icons.delete_outline,
        danger: true,
        visible: (c) => c.status != 'RESOLVED' && c.status != 'CLOSED',
        run: (context, c) => confirmAndRun(context,
            title: 'Delete',
            message: 'Delete ${c.complaintNumber}?',
            danger: true,
            action: () => api.delete(c.id)),
      ),
    ],
    listActions: [
      if (!isAdmin)
        ListAction(
          'New complaint',
          Icons.add,
          (context) => showAppForm(
            context,
            title: 'New complaint',
            submitLabel: 'Submit',
            fields: [
              const FormFieldSpec('subject', 'Subject', required: true),
              const FormFieldSpec('description', 'Description',
                  type: FieldType.multiline, required: true),
              FormFieldSpec('category', 'Category',
                  type: FieldType.dropdown,
                  initial: 'OTHER',
                  options: choiceOptions(Choices.complaintCategory)),
              FormFieldSpec('priority', 'Priority',
                  type: FieldType.dropdown,
                  initial: 'MEDIUM',
                  options: choiceOptions(Choices.priority)),
              const FormFieldSpec('assignment_id', 'Assignment ID (optional)',
                  type: FieldType.integer),
            ],
            onSubmit: (values, _) =>
                api.create(ComplaintCreateRequest.fromForm(values)),
          ),
        ),
    ],
    filters: !isAdmin
        ? const []
        : [
            choiceFilter('Status', Choices.complaintStatus, api.byStatus),
            choiceFilter('Priority', Choices.priority, api.byPriority),
          ],
  );
}
