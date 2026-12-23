import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../models/care_requests/care_request_model.dart';
import '../../models/payments/payment_model.dart';
import '../../models/request/assignment_requests.dart';
import '../../models/request/care_request_requests.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../utils/schedule.dart';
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
          noPast: true,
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
    onSubmit: (values, _) async {
      // No booking in the past.
      final past = pastDateTimeError(values['preferred_date'], values['preferred_time']);
      if (past != null) throw ApiException(past);
      return existing == null
          ? services.careRequests
              .create(CareRequestCreateRequest.fromForm(values))
          : services.careRequests.update(CareRequestUpdateRequest.fromForm(
              <String, dynamic>{...values, 'request_id': existing.id}));
    },
  );
}

ResourceConfig<CareRequestModel> careRequestConfig(BuildContext context) {
  final services = context.services;
  final api = services.careRequests;
  final lookup = context.lookup;
  final isAdmin = context.isAdmin;
  final isCustomer = context.isCustomer;

  // Money received for each request, filled when the list loads.
  final paidByRequest = <int, double>{};
  Loader<CareRequestModel> withPayments(Loader<CareRequestModel> load) =>
      () async {
        final requests = await load();
        var payments = const <PaymentModel>[];
        try {
          payments = await services.payments.all();
        } catch (_) {
          // The list still shows without payment totals.
        }
        paidByRequest.clear();
        for (final p in payments) {
          final id = p.careRequestId ?? p.careRequest;
          if (id == null || p.status != 'SUCCESS') continue;
          paidByRequest[id] =
              (paidByRequest[id] ?? 0) + (double.tryParse(p.amount) ?? 0);
        }
        return requests;
      };
  double paidFor(CareRequestModel r) => paidByRequest[r.id] ?? 0;
  double? dueFor(CareRequestModel r) {
    final total = double.tryParse(r.estimatedAmount ?? '');
    if (total == null) return null;
    final due = total - paidFor(r);
    return due < 0 ? 0 : due;
  }

  String caretakersText(CareRequestModel r) => r.caretakers.isEmpty
      ? 'Not assigned yet'
      : r.caretakers
          .map((c) => '${c.name} (${Fmt.label(c.status)})')
          .join(', ');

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
    load: isAdmin ? withPayments(api.all) : api.mine,
    emptyMessage: 'No care requests yet.',
    titleOf: (r) => '${r.serviceName} - ${r.patientName}',
    subtitleOf: (r) =>
        'Preferred ${Fmt.date(r.preferredDate)}'
        '${isAdmin ? '\n${r.customerEmail}' : ''}',
    statusOf: (r) => r.status,
    fields: [
      InfoField('Customer', (r) => r.customerName ?? r.customerEmail,
          column: isAdmin),
      if (isAdmin) ...[
        InfoField('Accepted by (caretaker admin)',
            (r) => r.handledByName ?? 'Not accepted yet',
            column: true),
        InfoField('Caretaker', caretakersText, column: true),
        InfoField('Amount', (r) => Fmt.money(r.estimatedAmount)),
        InfoField('Paid', (r) => Fmt.money(paidFor(r).toStringAsFixed(2)),
            column: true),
        InfoField('Due', (r) => Fmt.money(dueFor(r)?.toStringAsFixed(2)),
            column: true),
        InfoField('Accepted on', (r) => Fmt.dateTime(r.handledAt)),
        InfoField('Customer phone', (r) => r.customerPhone),
      ],
      InfoField('Patient', (r) => r.patientName),
      InfoField('Ladies / gents', (r) => switch (r.patientGender) {
            'FEMALE' => 'Ladies',
            'MALE' => 'Gents',
            _ => r.patientGender,
          }),
      InfoField('Patient age',
          (r) => r.patientAge == null ? null : '${r.patientAge} yrs'),
      InfoField('Doctor', (r) => r.doctorName),
      InfoField('Service', (r) => r.serviceName),
      InfoField('Care basis', (r) => r.careBasis == null ? null : Fmt.label(r.careBasis)),
      InfoField('Patient stays', (r) => r.careLocation == 'CENTER'
          ? 'Caretaker center${r.careCenterName == null ? '' : ': ${r.careCenterName}'}'
          : r.careLocation == null ? null : 'At home'),
      InfoField('Duty time', (r) => r.timeFrom == null
          ? null
          : '${Fmt.time(r.timeFrom)} to ${Fmt.time(r.timeTo) ?? '-'}'),
<<<<<<< HEAD
      InfoField('Caretaker food by', (r) => r.mealsBy == null ? null : Fmt.label(r.mealsBy)),
      InfoField('Caretaker stay by',
          (r) => r.accommodationBy == null ? null : Fmt.label(r.accommodationBy)),
=======
>>>>>>> 1497d10 (updated code 231226)
      InfoField('Payment status',
          (r) => r.paymentStatus == null ? null : Fmt.label(r.paymentStatus)),
      InfoField('Address', (r) => r.addressDetails),
      InfoField('Preferred date', (r) => Fmt.date(r.preferredDate),
          column: true),
      InfoField('Preferred time', (r) => Fmt.time(r.preferredTime)),
      InfoField('Medical condition', (r) => r.medicalCondition),
      InfoField('Injury details', (r) => r.injuryDetails),
      InfoField('Requirements', (r) => r.additionalRequirements),
      InfoField('Admin notes', (r) => r.adminNotes),
      InfoField('Rejection reason', (r) => r.rejectionReason),
      InfoField('Created', (r) => Fmt.dateTime(r.createdAt),
          column: !isAdmin),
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
            choiceFilter('Status', Choices.careRequestStatus,
                (status) => withPayments(() => api.byStatus(status))()),
            dateRangeFilter('Created between',
                (from, to) => withPayments(() => api.byDate(from, to))()),
            valueFilter(
              'Server search',
              const FormFieldSpec('search', 'Search text', required: true),
              (value) => withPayments(() => api.search('$value'))(),
            ),
          ],
  );
}
