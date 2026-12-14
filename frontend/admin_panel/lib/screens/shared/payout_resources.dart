import 'package:flutter/material.dart';

import '../../models/payouts/payout_model.dart';
import '../../utils/helpers.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import 'context_ext.dart';

/// Admin: what is owed to / paid to caretakers. A pending payout is added
/// automatically when a caretaker completes a job.
ResourceConfig<PayoutModel> payoutConfig(BuildContext context) {
  final api = context.services.payouts;
  final lookup = context.lookup;
  Future<List<PayoutModel>> load([String? status]) async =>
      (await api.all(status: status)).items;
  return ResourceConfig<PayoutModel>(
    title: 'Caretaker Payouts',
    icon: Icons.account_balance_wallet_outlined,
    load: load,
    emptyMessage: 'No caretaker payouts yet.',
    notice: 'A pending payout is added automatically when a caretaker '
        'completes a job. Pay it, then mark it paid with the UTR / reference.',
    titleOf: (p) => '${Fmt.money(p.amount) ?? '-'} - ${p.caretakerName ?? p.caretakerEmail}',
    subtitleOf: (p) => [p.description, p.patientName]
        .whereType<String>()
        .where((x) => x.isNotEmpty)
        .join(' - '),
    statusOf: (p) => p.status,
    fields: [
      InfoField('Caretaker', (p) => p.caretakerName ?? p.caretakerEmail,
          column: true),
      InfoField('Amount', (p) => Fmt.money(p.amount), column: true),
      InfoField('For', (p) => p.description),
      InfoField('Patient', (p) => p.patientName),
      InfoField('Reference', (p) => p.paymentReference),
      InfoField('Paid at', (p) => Fmt.dateTime(p.paidAt)),
      InfoField('Added', (p) => Fmt.dateTime(p.createdAt), column: true),
    ],
    actions: [
      ItemAction(
        label: 'Mark paid',
        icon: Icons.check_circle_outline,
        visible: (p) => p.status == 'PENDING',
        run: (context, p) => showAppForm(
          context,
          title: 'Mark paid',
          submitLabel: 'Mark paid',
          fields: [
            FormFieldSpec('amount', 'Amount',
                type: FieldType.decimal, required: true, initial: p.amount),
            const FormFieldSpec('payment_reference', 'UTR / transaction ref',
                required: true),
          ],
          onSubmit: (values, _) => api.markPaid(p.id,
              reference: values['payment_reference']?.toString() ?? '',
              amount: values['amount']),
        ),
      ),
      ItemAction(
        label: 'Cancel payout',
        icon: Icons.cancel_outlined,
        danger: true,
        visible: (p) => p.status == 'PENDING',
        run: (context, p) => confirmAndRun(context,
            title: 'Cancel payout',
            message: 'Cancel this payout of ${Fmt.money(p.amount)}?',
            danger: true,
            action: () => api.cancel(p.id)),
      ),
    ],
    listActions: [
      ListAction(
        'Add payout',
        Icons.add,
        (context) => showAppForm(
          context,
          title: 'Add payout',
          fields: [
            FormFieldSpec('caretaker_id', 'Caretaker',
                type: FieldType.dropdown,
                required: true,
                loadOptions: lookup.caretakerUsers),
            const FormFieldSpec('amount', 'Amount',
                type: FieldType.decimal, required: true),
            const FormFieldSpec('description', 'For (e.g. bonus, extra visit)'),
          ],
          onSubmit: (values, _) => api.create(
              caretakerUserId: int.parse('${values['caretaker_id']}'),
              amount: values['amount'] ?? '',
              description: values['description']?.toString()),
        ),
      ),
    ],
    filters: [
      ListFilter<PayoutModel>.fixed('Pending', () => load('PENDING')),
      ListFilter<PayoutModel>.fixed('Paid', () => load('PAID')),
    ],
  );
}
