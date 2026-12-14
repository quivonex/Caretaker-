import 'package:flutter/material.dart';

import '../../models/care_requests/care_request_model.dart';
import '../../models/request/assignment_requests.dart';
import '../../models/request/care_request_requests.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/cards/care_status_timeline.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import 'context_ext.dart';
import 'notification_resources.dart';
import 'options.dart';
import 'payment_resources.dart';
import 'prompts.dart';

/// Create (or edit [existing]) a care request as a customer.
Future<bool> careRequestForm(BuildContext context,
    {CareRequestModel? existing, int? serviceId}) {
  final services = context.services;
  final lookup = context.lookup;
  return showAppForm(
    context,
    title: existing == null ? 'New care request' : 'Edit care request',
    submitLabel: existing == null ? 'Submit request' : 'Save',
    fields: [
      FormFieldSpec('patient', 'Patient',
          type: FieldType.dropdown,
          required: true,
          initial: existing?.patient,
          loadOptions: lookup.patients,
          helper: 'Add patients in the Patients section first.'),
      FormFieldSpec('service', 'Service',
          type: FieldType.dropdown,
          required: true,
          initial: existing?.service ?? serviceId,
          loadOptions: lookup.careServices),
      FormFieldSpec('address', 'Address',
          type: FieldType.dropdown,
          required: true,
          initial: existing?.address,
          loadOptions: lookup.addresses,
          helper: 'Add addresses in the Addresses section first.'),
      FormFieldSpec('preferred_date', 'Preferred date',
          type: FieldType.date,
          required: true,
          initial: existing?.preferredDate),
      FormFieldSpec('preferred_time', 'Preferred time',
          type: FieldType.time, initial: existing?.preferredTime),
      FormFieldSpec('medical_condition', 'Medical condition',
          type: FieldType.multiline, initial: existing?.medicalCondition),
      FormFieldSpec('injury_details', 'Injury details',
          type: FieldType.multiline, initial: existing?.injuryDetails),
      FormFieldSpec('additional_requirements', 'Additional requirements',
          type: FieldType.multiline,
          initial: existing?.additionalRequirements),
    ],
    onSubmit: (values, _) => existing == null
        ? services.careRequests
            .create(CareRequestCreateRequest.fromForm(values))
        : services.careRequests.update(CareRequestUpdateRequest.fromForm(
            <String, dynamic>{...values, 'request_id': existing.id})),
  );
}

ResourceConfig<CareRequestModel> careRequestConfig(BuildContext context) {
  final services = context.services;
  final api = services.careRequests;
  final lookup = context.lookup;
  final isAdmin = context.isAdmin;
  final isCustomer = context.isCustomer;

  Future<bool> changeStatus(
          BuildContext context, CareRequestModel r, String status,
          {List<FormFieldSpec> fields = const []}) =>
      showAppForm(
        context,
        title: 'Set status: ${Fmt.label(status)}',
        submitLabel: 'Confirm',
        fields: fields,
        onSubmit: (values, _) => api.updateStatus(
            CareRequestStatusRequest.fromForm(<String, dynamic>{
          ...values,
          'request_id': r.id,
          'status': status,
        })),
      );

  return ResourceConfig<CareRequestModel>(
    title: isCustomer ? 'My Care Requests' : 'Care Requests',
    icon: Icons.assignment_outlined,
    load: isAdmin ? api.all : api.mine,
    emptyMessage: 'No care requests yet.',
    titleOf: (r) => '${r.serviceName} - ${r.patientName}',
    subtitleOf: (r) =>
        'Preferred ${Fmt.date(r.preferredDate)}'
        '${isAdmin ? '\n${r.customerEmail}' : ''}',
    statusOf: (r) => r.status,
    fields: [
      InfoField('Customer', (r) => r.customerEmail, column: isAdmin),
      InfoField('Patient', (r) => r.patientName),
      InfoField('Service', (r) => r.serviceName),
      InfoField('Address', (r) => r.addressDetails),
      InfoField('Preferred date', (r) => Fmt.date(r.preferredDate),
          column: true),
      InfoField('Preferred time', (r) => Fmt.time(r.preferredTime)),
      InfoField('Medical condition', (r) => r.medicalCondition),
      InfoField('Injury details', (r) => r.injuryDetails),
      InfoField('Requirements', (r) => r.additionalRequirements),
      InfoField('Admin notes', (r) => r.adminNotes),
      InfoField('Rejection reason', (r) => r.rejectionReason),
      InfoField('Created', (r) => Fmt.dateTime(r.createdAt), column: true),
    ],
    extra: (context, r) => CareStatusTimeline(status: r.status),
    actions: [
      if (isCustomer) ...[
        ItemAction(
          label: 'Edit',
          icon: Icons.edit_outlined,
          visible: (r) => r.status == 'PENDING',
          run: (context, r) => careRequestForm(context, existing: r),
        ),
        ItemAction(
          label: 'Pay',
          icon: Icons.payments_outlined,
          visible: (r) => r.status != 'CANCELLED' && r.status != 'REJECTED',
          run: (context, r) => createPaymentForm(context, careRequestId: r.id),
        ),
        ItemAction(
          label: 'Cancel request',
          icon: Icons.cancel_outlined,
          danger: true,
          visible: (r) => r.status == 'PENDING' || r.status == 'REVIEWING',
          run: (context, r) => confirmAndRun(context,
              title: 'Cancel request',
              message: 'Cancel this care request?',
              danger: true,
              action: () => api.cancel(r.id)),
        ),
      ],
      if (isAdmin) ...[
        ItemAction(
          label: 'Mark reviewing',
          icon: Icons.visibility_outlined,
          visible: (r) => r.status == 'PENDING',
          run: (context, r) => runAction(
              context,
              () => api.updateStatus(CareRequestStatusRequest(
                  requestId: r.id, status: 'REVIEWING'))),
        ),
        ItemAction(
          label: 'Approve',
          icon: Icons.check_circle_outline,
          visible: (r) => r.status == 'PENDING' || r.status == 'REVIEWING',
          run: (context, r) => changeStatus(context, r, 'APPROVED', fields: [
            FormFieldSpec('admin_notes', 'Admin notes',
                type: FieldType.multiline,
                initial: r.adminNotes.isEmpty ? null : r.adminNotes),
          ]),
        ),
        ItemAction(
          label: 'Reject',
          icon: Icons.block,
          danger: true,
          visible: (r) =>
              const ['PENDING', 'REVIEWING', 'APPROVED'].contains(r.status),
          run: (context, r) =>
              changeStatus(context, r, 'REJECTED', fields: const [
            FormFieldSpec('rejection_reason', 'Reason',
                type: FieldType.multiline, required: true),
          ]),
        ),
        ItemAction(
          label: 'Assign caretaker',
          icon: Icons.person_add_alt,
          visible: (r) => r.status == 'APPROVED',
          run: (context, r) => showAppForm(
            context,
            title: 'Assign caretaker',
            submitLabel: 'Assign',
            fields: [
              FormFieldSpec('caretaker', 'Caretaker',
                  type: FieldType.dropdown,
                  required: true,
                  loadOptions: lookup.caretakerUsers),
              const FormFieldSpec('admin_notes', 'Admin notes',
                  type: FieldType.multiline),
            ],
            onSubmit: (values, _) => services.assignments.create(
                AssignmentCreateRequest.fromForm(
                    <String, dynamic>{...values, 'care_request': r.id})),
          ),
        ),
        ItemAction(
          label: 'Change status',
          icon: Icons.swap_horiz,
          run: (context, r) => showAppForm(
            context,
            title: 'Change status',
            fields: [
              FormFieldSpec('status', 'Status',
                  type: FieldType.dropdown,
                  required: true,
                  initial: r.status,
                  options: choiceOptions(Choices.careRequestStatus),
                  helper:
                      'Manual change. It does not update the related assignment.'),
              const FormFieldSpec('admin_notes', 'Admin notes',
                  type: FieldType.multiline),
            ],
            onSubmit: (values, _) => api.updateStatus(
                CareRequestStatusRequest.fromForm(
                    <String, dynamic>{...values, 'request_id': r.id})),
          ),
        ),
        ItemAction(
          label: 'Notify customer',
          icon: Icons.send_outlined,
          run: (context, r) =>
              sendNotificationForm(context, recipientId: r.customer),
        ),
      ],
    ],
    listActions: [
      if (isCustomer) ListAction('New request', Icons.add, careRequestForm),
    ],
    filters: !isAdmin
        ? const []
        : [
            choiceFilter('Status', Choices.careRequestStatus, api.byStatus),
            dateRangeFilter('Created between', api.byDate),
            valueFilter(
              'Server search',
              const FormFieldSpec('search', 'Search text', required: true),
              (value) => api.search('$value'),
            ),
          ],
  );
}
