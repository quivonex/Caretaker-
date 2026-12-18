import 'package:flutter/material.dart';

import '../../models/equipment/equipment_request_model.dart';
import '../../models/payments/payment_model.dart';
import '../../utils/helpers.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import 'context_ext.dart';
import 'prompts.dart';

const List<String> equipmentStatus = [
  'PENDING', 'APPROVED', 'DELIVERED', 'RETURNED', 'CANCELLED', 'REJECTED',
];

/// Every customer's instrument requests: approve with an amount, mark
/// delivered / returned, or reject.
ResourceConfig<EquipmentRequestModel> equipmentConfig(BuildContext context) {
  final api = context.services.equipment;
  final paymentsApi = context.services.payments;
  final isAdmin = context.isAdmin;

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
                initial: e.quotedAmount),
          FormFieldSpec('admin_notes', 'Note for customer',
              type: FieldType.multiline, initial: e.adminNotes),
        ],
        onSubmit: (values, _) => api.updateStatus(e.id,
            status: status,
            quotedAmount: values['quoted_amount'],
            adminNotes: values['admin_notes']?.toString()),
      );

  // Money received for each instrument request (admins only).
  final paid = <int, double>{};
  Future<List<EquipmentRequestModel>> loadAll() async {
    final items = await api.all();
    var payments = const <PaymentModel>[];
    try {
      payments = await paymentsApi.all();
    } catch (_) {
      // The list still shows without payment totals.
    }
    paid.clear();
    for (final p in payments) {
      final id = p.equipmentRequestId;
      if (id == null || p.status != 'SUCCESS') continue;
      paid[id] = (paid[id] ?? 0) + (double.tryParse(p.amount) ?? 0);
    }
    return items;
  }

  String? dueOf(EquipmentRequestModel e) {
    final total = double.tryParse(e.quotedAmount ?? '');
    if (total == null) return null;
    final due = total - (paid[e.id] ?? 0);
    return (due < 0 ? 0 : due).toStringAsFixed(2);
  }

  return ResourceConfig<EquipmentRequestModel>(
    title: isAdmin ? 'Instrument Requests' : 'My Instrument Requests',
    icon: Icons.medical_services_outlined,
    load: isAdmin ? loadAll : api.mine,
    emptyMessage: isAdmin
        ? 'No instrument requests.'
        : 'No instrument requests yet. Tap "Request instrument" to ask for one.',
    notice: isAdmin
        ? null
        : 'The admin approves your request and sets the amount. '
            'Then you can pay here.',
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
      InfoField('Type', (e) => Fmt.label(e.requestType), column: true),
      InfoField('Needed from', (e) => Fmt.date(e.requiredFrom), column: !isAdmin),
      InfoField('Days', (e) => '${e.durationDays}'),
      InfoField('Address', (e) => e.addressDetails),
      InfoField('Amount', (e) => Fmt.money(e.quotedAmount), column: true),
      InfoField('Notes', (e) => e.notes),
      InfoField('Admin note', (e) => e.adminNotes),
      InfoField('Instrument', (e) => e.equipmentName),
      InfoField('Quantity', (e) => '${e.quantity}'),
      if (isAdmin) ...[
        InfoField('Paid', (e) => Fmt.money((paid[e.id] ?? 0).toStringAsFixed(2)),
            column: true),
        InfoField('Due', (e) => Fmt.money(dueOf(e)), column: true),
      ],
      InfoField('Handled by', (e) => e.handledByEmail ?? 'Not accepted yet',
          column: isAdmin),
      InfoField('Requested', (e) => Fmt.dateTime(e.createdAt)),
    ],
    actions: [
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
    filters: [
      if (isAdmin)
        choiceFilter('Status', equipmentStatus,
            (status) => api.all(status: status)),
    ],
  );
}
