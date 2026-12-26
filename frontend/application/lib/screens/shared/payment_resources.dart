import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../models/payments/payment_model.dart';
import '../../models/request/payment_requests.dart';
import '../../services/razorpay_checkout.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import 'context_ext.dart';
import 'invoice_resources.dart';
import 'options.dart';
import 'prompts.dart';

/// Customer pays for a care request or a subscription:
/// online with Razorpay, or by recording an offline payment.
Future<bool> createPaymentForm(BuildContext context,
    {int? careRequestId, int? subscriptionId, int? equipmentRequestId}) async {
  final online = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    builder: (sheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.bolt_outlined),
            title: const Text('Pay online'),
            subtitle: const Text('UPI, card, net banking or wallet (Razorpay)'),
            onTap: () => Navigator.pop(sheet, true),
          ),
          ListTile(
            leading: const Icon(Icons.receipt_long_outlined),
            title: const Text('Record offline payment'),
            subtitle: const Text('Cash or other. An administrator verifies it.'),
            onTap: () => Navigator.pop(sheet, false),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (online == null || !context.mounted) return false;
  if (online) {
    return payOnline(context,
        careRequestId: careRequestId,
        subscriptionId: subscriptionId,
        equipmentRequestId: equipmentRequestId);
  }
  return _offlinePaymentForm(context,
      careRequestId: careRequestId,
        subscriptionId: subscriptionId,
        equipmentRequestId: equipmentRequestId);
}

/// Razorpay: server order -> Checkout -> server verifies the signature.
Future<bool> payOnline(BuildContext context,
    {int? careRequestId, int? subscriptionId, int? equipmentRequestId}) {
  final api = context.services.payments;
  return runAction(context, () async {
    final order = await api.razorpayCreateOrder(
        careRequestId: careRequestId,
        subscriptionId: subscriptionId,
        equipmentRequestId: equipmentRequestId);
    final result = await RazorpayCheckout.pay(order);
    return api.razorpayVerify(
      orderId: result.orderId,
      paymentId: result.paymentId,
      signature: result.signature,
    );
  });
}

/// Customer records an offline payment that an admin verifies later.
Future<bool> _offlinePaymentForm(BuildContext context,
    {int? careRequestId, int? subscriptionId, int? equipmentRequestId}) {
  final services = context.services;
  return showAppForm(
    context,
    title: 'Make payment',
    submitLabel: 'Submit payment',
    fields: [
      FormFieldSpec('payment_method', 'Payment method',
          type: FieldType.dropdown,
          required: true,
          options: choiceOptions(Choices.paymentMethod),
          helper:
              'The amount is set by the server. An administrator verifies the payment.'),
      const FormFieldSpec('notes', 'Notes', type: FieldType.multiline),
    ],
    onSubmit: (values, _) async {
      // Avoid a second payment while one is pending or already successful.
      final existing = await services.payments.mine();
      final duplicate = existing.any((p) =>
          (p.status == 'PENDING' || p.status == 'SUCCESS') &&
          ((careRequestId != null && p.careRequestId == careRequestId) ||
              (subscriptionId != null && p.subscriptionId == subscriptionId) ||
              (equipmentRequestId != null &&
                  p.equipmentRequestId == equipmentRequestId)));
      if (duplicate) {
        throw const ApiException(
            'A pending or successful payment already exists. See Payments.');
      }
      return services.payments.create(PaymentCreateRequest.fromForm(<String, dynamic>{
        ...values,
        if (careRequestId != null) 'care_request_id': careRequestId,
        if (subscriptionId != null) 'subscription_id': subscriptionId,
        if (equipmentRequestId != null)
          'equipment_request_id': equipmentRequestId,
      }));
    },
  );
}

String paymentPurpose(PaymentModel p) {
  if (p.purpose != null && p.purpose!.isNotEmpty) return p.purpose!;
  if (p.careRequestId != null) return 'Care request';
  if (p.equipmentRequestId != null) return 'Instrument';
  if (p.subscriptionId != null) return 'Subscription';
  return '-';
}

ResourceConfig<PaymentModel> paymentConfig(BuildContext context) {
  final api = context.services.payments;
  final isAdmin = context.isAdmin;
  return ResourceConfig<PaymentModel>(
    title: 'Payments',
    icon: Icons.payments_outlined,
    load: isAdmin ? api.all : api.mine,
    emptyMessage: 'No payments yet.',
    notice: isAdmin
        ? null
        : 'Pay from a care request, a plan, an approved instrument request, '
            'or tap "Pay now" on a pending payment.',
    titleOf: (p) => Fmt.money(p.amount) ?? '-',
    subtitleOf: (p) =>
        isAdmin ? '${paymentPurpose(p)} - ${p.customerEmail}' : paymentPurpose(p),
    statusOf: (p) => p.status,
    fields: [
      InfoField('For', paymentPurpose, column: true),
      InfoField('Customer', (p) => p.customerEmail, column: isAdmin),
      InfoField('Method', (p) => Fmt.label(p.paymentMethod), column: true),
      InfoField('Transaction ID', (p) => p.transactionId),
      InfoField('Verification reference', (p) => p.verificationReference),
      InfoField('Verified by', (p) => p.verifiedByEmail),
      InfoField('Verified at', (p) => Fmt.dateTime(p.verifiedAt)),
      InfoField('Refund reference', (p) => p.refundReference),
      InfoField('Refund reason', (p) => p.refundReason),
      InfoField('Notes', (p) => p.notes),
      InfoField('Created', (p) => Fmt.dateTime(p.createdAt), column: true),
    ],
    actions: [
      ItemAction(
        label: 'Download invoice',
        icon: Icons.download_outlined,
        visible: (p) => p.invoiceId != null,
        run: (context, p) => downloadInvoice(context, p.invoiceId!),
      ),
      if (!isAdmin)
        ItemAction(
          label: 'Pay now (online)',
          icon: Icons.bolt_outlined,
          visible: (p) => p.status == 'PENDING' || p.status == 'FAILED',
          run: (context, p) => payOnline(context,
              careRequestId: p.careRequestId,
              subscriptionId: p.subscriptionId,
              equipmentRequestId: p.equipmentRequestId),
        ),
      if (isAdmin) ...[
            ItemAction(
              label: 'Verify as paid',
              icon: Icons.verified_outlined,
              visible: (p) => p.status == 'PENDING',
              run: (context, p) => showAppForm(
                context,
                title: 'Verify payment',
                submitLabel: 'Mark successful',
                fields: const [
                  FormFieldSpec('verification_reference', 'Verification reference',
                      required: true),
                ],
                onSubmit: (values, _) => api.verify(PaymentVerifyRequest.fromForm(
                    <String, dynamic>{
                      ...values,
                      'payment_id': p.id,
                      'status': 'SUCCESS',
                    })),
              ),
            ),
            ItemAction(
              label: 'Mark failed',
              icon: Icons.cancel_outlined,
              danger: true,
              visible: (p) => p.status == 'PENDING',
              run: (context, p) => confirmAndRun(context,
                  title: 'Mark failed',
                  message: 'Mark this payment as failed?',
                  danger: true,
                  action: () => api.verify(
                      PaymentVerifyRequest(paymentId: p.id, status: 'FAILED'))),
            ),
            ItemAction(
              label: 'Create invoice',
              icon: Icons.receipt_long_outlined,
              visible: (p) => p.status == 'SUCCESS' && p.invoiceId == null,
              run: (context, p) => createInvoiceForm(context, paymentId: p.id),
            ),
            ItemAction(
              label: 'Request refund',
              icon: Icons.undo,
              visible: (p) => p.status == 'SUCCESS',
              run: (context, p) => showAppForm(
                context,
                title: 'Refund payment',
                fields: const [
                  FormFieldSpec('refund_reason', 'Reason',
                      type: FieldType.multiline, required: true),
                ],
                onSubmit: (values, _) => api.refund(PaymentRefundRequest.fromForm(
                    <String, dynamic>{...values, 'payment_id': p.id})),
              ),
            ),
            ItemAction(
              label: 'Mark refund done',
              icon: Icons.check_circle_outline,
              visible: (p) => p.status == 'REFUND_PENDING',
              run: (context, p) => showAppForm(
                context,
                title: 'Mark refund done',
                submitLabel: 'Submit refund',
                fields: const [
                  FormFieldSpec('refund_reference',
                      'Refund reference (UTR / Transaction ID)',
                      required: true),
                ],
                onSubmit: (values, _) => api.markRefundDone(
                  paymentId: p.id,
                  refundReference:
                      '${values['refund_reference'] ?? ''}'.trim(),
                ),
              ),
            ),
            ItemAction(
              label: 'Edit notes',
              icon: Icons.edit_note,
              run: (context, p) => showAppForm(
                context,
                title: 'Payment notes',
                fields: [
                  FormFieldSpec('notes', 'Notes',
                      type: FieldType.multiline,
                      required: true,
                      initial: p.notes),
                ],
                onSubmit: (values, _) => api.updateNotes(
                    PaymentUpdateRequest.fromForm(
                        <String, dynamic>{...values, 'payment_id': p.id})),
              ),
            ),
            ItemAction(
              label: 'Delete',
              icon: Icons.delete_outline,
              danger: true,
              run: (context, p) => confirmAndRun(context,
                  title: 'Delete',
                  message: 'Delete this payment?',
                  danger: true,
                  action: () => api.delete(p.id)),
            ),
          ],
    ],
    filters: !isAdmin
        ? [
            ListFilter<PaymentModel>.fixed('Pending', () async =>
                (await api.mine())
                    .where((p) => p.status == 'PENDING' || p.status == 'FAILED')
                    .toList()),
            ListFilter<PaymentModel>.fixed('Paid', () async =>
                (await api.mine()).where((p) => p.status == 'SUCCESS').toList()),
          ]
        : [
            choiceFilter('Status', Choices.paymentStatus, api.byStatus),
            dateFilter('Payment date', api.byDate),
          ],
  );
}
