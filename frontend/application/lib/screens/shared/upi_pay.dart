import 'package:flutter/material.dart' hide Text;
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../config/app_config.dart';
import '../../models/payments/commission_models.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/simple/simple_design.dart' show SimpleCard;
import '../../widgets/text_fields/form_field_spec.dart';
import 'context_ext.dart';
import 'options.dart';
import 'payout_pay.dart';

/// Customer pays the caretaker admin straight to their UPI (QR scan or UPI
/// app), then sends the UTR. No Razorpay here: the money goes to the
/// caretaker admin's own account and they verify it.
/// Returns true when a payment was sent for verification.
Future<bool> showUpiPaySheet(
  BuildContext context, {
  int? careRequestId,
  int? equipmentRequestId,
  String? amount,
  String? title,
}) async {
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _UpiPaySheet(
      careRequestId: careRequestId,
      equipmentRequestId: equipmentRequestId,
      amount: amount,
      title: title,
    ),
  );
  return sent ?? false;
}

class _UpiPaySheet extends StatefulWidget {
  const _UpiPaySheet({
    this.careRequestId,
    this.equipmentRequestId,
    this.amount,
    this.title,
  });

  final int? careRequestId;
  final int? equipmentRequestId;
  final String? amount;
  final String? title;

  @override
  State<_UpiPaySheet> createState() => _UpiPaySheetState();
}

class _UpiPaySheetState extends State<_UpiPaySheet> {
  late Future<PayeeInfo?> _payee;
  bool _openedUpi = false;

  @override
  void initState() {
    super.initState();
    _payee = context.services.payments.payee(
        careRequestId: widget.careRequestId,
        equipmentRequestId: widget.equipmentRequestId);
  }

  void _snack(String text) => ScaffoldMessenger.maybeOf(context)
      ?.showSnackBar(SnackBar(content: Text(text)));

  String? _amount(PayeeInfo? p) =>
      (p?.amount ?? '').isNotEmpty ? p!.amount : widget.amount;

  String _note() => widget.careRequestId != null
      ? 'Care request ${widget.careRequestId}'
      : 'Instrument request ${widget.equipmentRequestId}';

  String _link(PayeeInfo p) =>
      (p.upiLink ?? '').isNotEmpty
          ? p.upiLink!
          : upiPayLink(p.upiId, p.payeeName, amount: _amount(p), note: _note());

  Future<void> _openUpiApp(PayeeInfo p) async {
    final link = _link(p);
    final ok = await launchUrl(Uri.parse(link),
        mode: LaunchMode.externalApplication);
    if (!mounted) return;
    if (ok) {
      setState(() => _openedUpi = true);
    } else {
      _snack('No UPI app found. Scan the QR from another phone.');
    }
  }

  Future<void> _sendUtr(PayeeInfo? p) async {
    final api = context.services.payments;
    final done = await showAppForm(
      context,
      title: 'Payment done',
      submitLabel: 'Send for verification',
      fields: [
        FormFieldSpec('amount', 'Amount paid',
            type: FieldType.decimal, required: true, initial: _amount(p)),
        const FormFieldSpec('utr_number', 'UTR / transaction ID',
            required: true,
            helper: '12 digit number shown in your UPI app after paying.'),
        const FormFieldSpec('screenshot', 'Payment screenshot (optional)',
            type: FieldType.image),
      ],
      onSubmit: (v, file) async {
        final utr = '${v['utr_number'] ?? ''}'.trim();
        if (utr.length < 6) {
          throw const ApiException('Enter the UTR from your UPI app.');
        }
        return api.submitUpi(
          careRequestId: widget.careRequestId,
          equipmentRequestId: widget.equipmentRequestId,
          amount: '${v['amount']}',
          utr: utr,
          screenshot: file,
        );
      },
    );
    if (done && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return FutureBuilder<PayeeInfo?>(
      future: _payee,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final p = snap.data;
        final hasUpi =
            p != null && (p.upiId.isNotEmpty || (p.upiLink ?? '').isNotEmpty);
        final hasQrImage = p != null && (p.upiQr ?? '').isNotEmpty;
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(trArgs('Pay {0}', [p?.payeeName ?? 'caretaker admin']),
                  style: t.titleLarge),
              if (widget.title != null)
                Text(widget.title!, style: t.bodySmall),
              if (p != null && p.paymentStatus != null) ...[
                const SizedBox(height: 8),
                Text(
                    [
                      paymentStatusLabel(p.paymentStatus),
                      if ((p.amountPaid ?? '0') != '0' &&
                          (p.amountPaid ?? '0.00') != '0.00')
                        'paid ${Fmt.money(p.amountPaid)}',
                      if ((p.amountPending ?? '0') != '0' &&
                          (p.amountPending ?? '0.00') != '0.00')
                        'waiting check ${Fmt.money(p.amountPending)}',
                    ].join(' - '),
                    style: t.bodyMedium
                        ?.copyWith(color: AppColors.primaryDark)),
              ],
              if ((p?.note ?? '').isNotEmpty)
                Text(p!.note!, style: t.bodySmall),
              const SizedBox(height: 12),
              if (snap.hasError)
                SimpleCard(
                  color: AppColors.dangerBg,
                  child: Text(snap.error is ApiException
                      ? (snap.error as ApiException).message
                      : 'Could not load payment details.'),
                )
              else if (hasQrImage)
                SimpleCard(
                  child: Column(children: [
                    if (_amount(p) != null)
                      Text(Fmt.money(_amount(p)) ?? '',
                          style: t.headlineSmall?.copyWith(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Image.network(AppConfig.mediaUrl(p.upiQr!),
                        height: 220,
                        errorBuilder: (_, __, ___) => const Text(
                            'QR image could not load. Use the UPI ID.')),
                    if (hasUpi) Text(p.upiId, style: t.bodyMedium),
                    Text('Scan with any UPI app', style: t.bodySmall),
                  ]),
                )
              else if (hasUpi)
                UpiQrCard(
                  link: _link(p),
                  upiId: p.upiId,
                  amount: _amount(p),
                  size: 200,
                )
              else
                SimpleCard(
                  color: AppColors.warningBg,
                  child: Text(
                      'The caretaker admin has not added a UPI QR yet. '
                      'Pay them directly and send the UTR below, or try '
                      'again later.',
                      style: t.bodyMedium),
                ),
              const SizedBox(height: 16),
              if (hasUpi)
                FilledButton.icon(
                  onPressed: () => _openUpiApp(p),
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: const Text('Pay with UPI app on this phone'),
                ),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                onPressed: () => _sendUtr(p),
                icon: const Icon(Icons.check_circle_outline),
                label: Text(_openedUpi
                    ? 'Paid? Send UTR for verification'
                    : 'Already paid? Send UTR'),
              ),
              const SizedBox(height: 10),
              Text(
                  'The money goes straight to the caretaker admin\'s UPI. '
                  'Your payment shows as Pending until they confirm it, '
                  'then Paid.',
                  style: t.bodySmall),
            ],
          ),
        );
      },
    );
  }
}
