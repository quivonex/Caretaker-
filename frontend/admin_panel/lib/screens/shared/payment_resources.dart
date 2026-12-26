import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../models/payments/payment_model.dart';
import '../../models/request/payment_requests.dart';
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

/// Customer records a payment for a care request or a subscription.
Future<bool> createPaymentForm(BuildContext context,
    {int? careRequestId, int? subscriptionId}) {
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
              (subscriptionId != null && p.subscriptionId == subscriptionId)));
      if (duplicate) {
        throw const ApiException(
            'A pending or successful payment already exists. See Payments.');
      }
      return services.payments.create(PaymentCreateRequest.fromForm(<String, dynamic>{
        ...values,
        if (careRequestId != null) 'care_request_id': careRequestId,
        if (subscriptionId != null) 'subscription_id': subscriptionId,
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
        : 'To pay, open a care request or a pending subscription. There is no online payment gateway.',
    titleOf: (p) => Fmt.money(p.amount) ?? '-',
    subtitleOf: (p) =>
        isAdmin ? '${paymentPurpose(p)} - ${p.customerEmail}' : paymentPurpose(p),
    statusOf: (p) => p.status,
    fields: [
      InfoField('For', paymentPurpose, column: true),
      InfoField('Customer', (p) => p.customerEmail, column: isAdmin),
      InfoField('Method', (p) => Fmt.label(p.paymentMethod), column: true),
      InfoField('Transaction ID', (p) => p.transactionId),
      InfoField('UPI UTR', (p) => p.utrNumber),
      InfoField('Paid to', (p) => p.paidToName),
      InfoField('Verification reference', (p) => p.verificationReference),
      InfoField('Verified by', (p) => p.verifiedByEmail),
      InfoField('Verified at', (p) => Fmt.dateTime(p.verifiedAt)),
      InfoField('Refund reference', (p) => p.refundReference),
      InfoField('Refund reason', (p) => p.refundReason),
      InfoField('Notes', (p) => p.notes),
      InfoField('Created', (p) => Fmt.dateTime(p.createdAt), column: true),
    ],
    actions: !isAdmin
        ? const []
        : [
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
              label: 'Download invoice',
              icon: Icons.download_outlined,
              visible: (p) => p.invoiceId != null,
              run: (context, p) => downloadInvoice(context, p.invoiceId!),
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
                title: 'Complete refund',
                submitLabel: 'Mark refunded',
                fields: const [
                  FormFieldSpec('refund_reference', 'Refund reference',
                      required: true),
                ],
                onSubmit: (values, _) => api.refundComplete(
                    PaymentRefundCompleteRequest.fromForm(<String, dynamic>{
                  ...values,
                  'payment_id': p.id,
                })),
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
              visible: (p) =>
                  p.status != 'SUCCESS' &&
                  p.status != 'REFUND_PENDING' &&
                  p.status != 'REFUNDED',
              run: (context, p) => confirmAndRun(context,
                  title: 'Delete',
                  message: 'Delete this payment?',
                  danger: true,
                  action: () => api.delete(p.id)),
            ),
          ],
    filters: !isAdmin
        ? const []
        : [
            choiceFilter('Status', Choices.paymentStatus, api.byStatus),
            dateFilter('Payment date', api.byDate),
          ],
  );
}
