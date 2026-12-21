import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../models/equipment/equipment_request_model.dart';
import '../../models/payments/payment_model.dart';
import '../../utils/helpers.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import 'context_ext.dart';
import 'options.dart';
import 'upi_pay.dart';
import 'prompts.dart';

const List<String> equipmentStatus = [
  'PENDING', 'APPROVED', 'DELIVERED', 'RETURNED', 'CANCELLED', 'REJECTED',
];
const List<String> equipmentRequestType = ['RENT', 'PURCHASE'];

/// Common instruments, so the customer can pick instead of typing.
const List<String> commonEquipment = [
  'Wheelchair',
  'Hospital bed',
  'Oxygen concentrator',
  'Oxygen cylinder',
  'BiPAP / CPAP machine',
  'Walker',
  'Patient monitor',
  'Suction machine',
  'Nebulizer',
  'Air mattress',
  'Other',
];

/// Customer asks for an instrument. The request goes to the caretaker
/// admin, who approves it and sets the amount.
Future<bool> equipmentRequestForm(BuildContext context) {
  final api = context.services.equipment;
  final lookup = context.lookup;
  return showAppForm(
    context,
    title: 'Request an instrument',
    submitLabel: 'Send request',
    fields: [
      FormFieldSpec('equipment_choice', 'Instrument',
          type: FieldType.dropdown,
          required: true,
          options: [for (final e in commonEquipment) Option(e, e)]),
      const FormFieldSpec('equipment_other', 'Instrument name (if Other)'),
      const FormFieldSpec('quantity', 'Quantity',
          type: FieldType.integer, required: true, initial: 1),
      FormFieldSpec('request_type', 'Rent or buy',
          type: FieldType.dropdown,
          required: true,
          initial: 'RENT',
          options: choiceOptions(equipmentRequestType)),
      const FormFieldSpec('required_from', 'Needed from',
          type: FieldType.date, required: true),
      const FormFieldSpec('duration_days', 'For how many days',
          type: FieldType.integer, required: true, initial: 7),
      FormFieldSpec('patient', 'Patient',
          type: FieldType.dropdown,
          required: true,
          loadOptions: lookup.patients,
          helper: 'Delivered to the address saved with the patient.'),
      const FormFieldSpec('notes', 'Notes', type: FieldType.multiline),
    ],
    onSubmit: (values, _) async {
      final choice = values['equipment_choice']?.toString() ?? '';
      final other = values['equipment_other']?.toString().trim() ?? '';
      final name = choice == 'Other' ? other : choice;
      if (name.isEmpty) {
        throw const ApiException('Please type the instrument name.');
      }
      return api.create(<String, dynamic>{
        'equipment_name': name,
        'quantity': values['quantity'],
        'request_type': values['request_type'],
        'required_from': values['required_from'],
        'duration_days': values['duration_days'],
        if (values['address'] != null) 'address': values['address'],
        if (values['patient'] != null) 'patient': values['patient'],
        if ((values['notes']?.toString() ?? '').isNotEmpty)
          'notes': values['notes'],
      });
    },
  );
}

ResourceConfig<EquipmentRequestModel> equipmentConfig(BuildContext context) {
  final api = context.services.equipment;
  final paymentsApi = context.services.payments;
  final isAdmin = context.isAdmin;

  // Requests that already have a pending or successful payment.
  final paid = <int>{};
  Future<List<EquipmentRequestModel>> loadMine() async {
    final items = await api.mine();
    var payments = const <PaymentModel>[];
    try {
      payments = await paymentsApi.mine();
    } catch (_) {
      // Pay stays visible; the backend still blocks a second payment.
    }
    paid
      ..clear()
      ..addAll([
        for (final p in payments)
          if (p.equipmentRequestId != null &&
              (p.status == 'PENDING' || p.status == 'SUCCESS'))
            p.equipmentRequestId!,
      ]);
    return items;
  }

  Future<bool> setStatus(BuildContext context, EquipmentRequestModel e,
          String status,
          {bool askAmount = false}) =>
      showAppForm(
        context,
        title: '${Fmt.label(status)}: ${e.equipmentName}',
        submitLabel: 'Save',
        fields: [
          if (askAmount)
            FormFieldSpec('quoted_amount', 'Amount to charge',
                type: FieldType.decimal,
                required: true,
                initial: e.quotedAmount ?? e.totalAmount),
          FormFieldSpec('admin_notes', 'Note for customer',
              type: FieldType.multiline, initial: e.adminNotes),
        ],
        onSubmit: (values, _) => api.updateStatus(e.id,
            status: status,
            quotedAmount: values['quoted_amount'],
            adminNotes: values['admin_notes']?.toString()),
      );

  return ResourceConfig<EquipmentRequestModel>(
    title: isAdmin ? 'Instrument Requests' : 'My Instrument Requests',
    icon: Icons.medical_services_outlined,
    load: isAdmin ? api.all : loadMine,
    emptyMessage: isAdmin
        ? 'No instrument requests.'
        : 'No instrument requests yet. Tap "Request instrument" to ask for one.',
    notice: isAdmin
        ? null
        : 'The caretaker admin approves your request. Then pay them by '
            'UPI QR here.',
    titleOf: (e) => '${e.equipmentName} x${e.quantity}',
    subtitleOf: (e) => isAdmin
        ? '${e.customerName ?? e.customerEmail} - ${Fmt.date(e.requiredFrom) ?? '-'}'
        : '${Fmt.label(e.requestType)} - from ${Fmt.date(e.requiredFrom) ?? '-'}',
    statusOf: (e) => e.status,
    fields: [
      InfoField('Number', (e) => e.requestNumber, column: true),
      InfoField('Customer', (e) => e.customerName ?? e.customerEmail,
          column: isAdmin),
      InfoField('Patient', (e) => e.patientName),
      InfoField('Type', (e) => e.requestType == 'PURCHASE'
          ? 'Buy'
          : 'Rent${e.rentBasis == null ? '' : ' (${e.rentBasis == 'MONTHLY' ? 'monthly' : 'daily'})'}',
          column: true),
      InfoField('Price', (e) => e.unitPrice == null
          ? null
          : '${Fmt.money(e.unitPrice)}${e.requestType == 'RENT' ? (e.rentBasis == 'MONTHLY' ? ' / month' : ' / day') : ' each'}'),
      InfoField('Needed from', (e) => Fmt.date(e.requiredFrom), column: true),
      InfoField('Days', (e) => '${e.durationDays}'),
      InfoField('Address', (e) => e.addressDetails),
      InfoField('Amount', (e) => Fmt.money(e.payable), column: true),
      InfoField('Payment', (e) => e.paymentStatus == null
          ? (paid.contains(e.id) ? 'Paid / waiting check' : null)
          : paymentStatusLabel(e.paymentStatus), column: true),
      InfoField('Notes', (e) => e.notes),
      InfoField('Admin note', (e) => e.adminNotes),
      InfoField('Handled by', (e) => e.handledByEmail),
      InfoField('Requested', (e) => Fmt.dateTime(e.createdAt)),
    ],
    actions: [
      if (!isAdmin) ...[
        ItemAction(
          label: 'Pay',
          icon: Icons.payments_outlined,
          visible: (e) => e.canPay && !paid.contains(e.id),
          run: (context, e) => showUpiPaySheet(context,
              equipmentRequestId: e.id,
              amount: e.payable,
              title: '${e.equipmentName} x${e.quantity}'),
        ),
        ItemAction(
          label: 'Cancel request',
          icon: Icons.cancel_outlined,
          danger: true,
          visible: (e) => e.status == 'PENDING',
          run: (context, e) => confirmAndRun(context,
              title: 'Cancel request',
              message: 'Cancel the request for ${e.equipmentName}?',
              danger: true,
              action: () => api.cancel(e.id)),
        ),
      ],
      // Caretaker admins sell / rent their own instruments.
      if (isAdmin) ...[
        ItemAction(
          label: 'Approve & set amount',
          icon: Icons.check_circle_outline,
          visible: (e) => e.status == 'PENDING',
          run: (context, e) =>
              setStatus(context, e, 'APPROVED', askAmount: true),
        ),
        ItemAction(
          label: 'Mark delivered',
          icon: Icons.local_shipping_outlined,
          visible: (e) => e.status == 'APPROVED',
          run: (context, e) => setStatus(context, e, 'DELIVERED'),
        ),
        ItemAction(
          label: 'Mark returned',
          icon: Icons.assignment_return_outlined,
          visible: (e) => e.status == 'DELIVERED',
          run: (context, e) => setStatus(context, e, 'RETURNED'),
        ),
        ItemAction(
          label: 'Reject',
          icon: Icons.block_outlined,
          danger: true,
          visible: (e) => e.status == 'PENDING' || e.status == 'APPROVED',
          run: (context, e) => setStatus(context, e, 'REJECTED'),
        ),
      ],
    ],
    listActions: [
      if (!isAdmin)
        ListAction('Request instrument', Icons.add, equipmentRequestForm),
    ],
    filters: [
      if (isAdmin)
        choiceFilter('Status', equipmentStatus,
            (status) => api.all(status: status)),
    ],
  );
}
