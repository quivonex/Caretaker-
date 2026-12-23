import 'package:flutter/material.dart' hide Text;

import '../../../l10n/tr_text.dart';
import '../../../api/api_exception.dart';
import '../../../config/app_config.dart';
import '../../../models/payments/commission_models.dart';
import '../../../models/payments/payment_model.dart';
import '../../../models/request/payment_requests.dart';
import '../../../services/razorpay_checkout.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/helpers.dart';
import '../../../widgets/common/async_view.dart';
import '../../../widgets/common/status_chip.dart';
import '../../../widgets/dialogs/dialogs.dart';
import '../../../widgets/simple/simple_design.dart' show SimpleCard;
import '../../shared/context_ext.dart';
import '../../shared/options.dart';
import 'common.dart';

/// Caretaker admin: UPI payments customers sent to me. Check the UTR in
/// your bank / UPI app, then confirm or reject.
class ReceivedUpiPaymentsView extends StatelessWidget {
  const ReceivedUpiPaymentsView({super.key});

  Future<void> _verify(BuildContext context, PaymentModel p, bool ok,
      Future<void> Function() reload) async {
    final api = context.services.payments;
    final done = await confirmAndRun(context,
        title: ok ? 'Confirm payment' : 'Reject payment',
        message: ok
            ? 'Did ${Fmt.money(p.amount)} with UTR ${p.utrNumber ?? '-'} reach '
                'your account?'
            : 'Mark this payment as not received?',
        danger: !ok,
        action: () => api.verify(PaymentVerifyRequest(
            paymentId: p.id,
            status: ok ? 'SUCCESS' : 'FAILED',
            verificationReference: p.utrNumber)));
    if (done) await reload();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return AsyncView<List<PaymentModel>>(
      load: context.services.payments.received,
      builder: (context, all, reload) {
        final waiting = all.where((p) => p.status == 'PENDING').toList();
        final done = all.where((p) => p.status != 'PENDING').toList();
        Widget tile(PaymentModel p) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SimpleCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Text(p.customerName ?? p.customerEmail,
                            style: t.titleSmall),
                      ),
                      Text(Fmt.money(p.amount) ?? '',
                          style: t.titleSmall
                              ?.copyWith(color: AppColors.primaryDark)),
                      const SizedBox(width: 8),
                      StatusChip(p.status),
                    ]),
                    InfoLine(Icons.receipt_long_outlined, p.purpose),
                    InfoLine(Icons.tag_rounded,
                        p.utrNumber == null ? null : 'UTR ${p.utrNumber}'),
                    InfoLine(Icons.schedule_rounded, Fmt.dateTime(p.createdAt)),
                    if (p.commission['amount'] != null)
                      InfoLine(Icons.percent_rounded,
                          'Commission ${p.commission['percent'] ?? ''}%: '
                          '${Fmt.money('${p.commission['amount']}')} '
                          '(${paymentStatusLabel('${p.commission['status']}')})'),
                    if ((p.paymentScreenshot ?? '').isNotEmpty)
                      TextButton.icon(
                        onPressed: () => showDialog<void>(
                          context: context,
                          builder: (_) => Dialog(
                            child: Image.network(
                                AppConfig.mediaUrl(p.paymentScreenshot!)),
                          ),
                        ),
                        icon: const Icon(Icons.image_outlined),
                        label: const Text('See screenshot'),
                      ),
                    if (p.status == 'PENDING') ...[
                      const SizedBox(height: 8),
                      Row(children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.danger),
                            onPressed: () => _verify(context, p, false, reload),
                            child: const Text('Not received'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => _verify(context, p, true, reload),
                            child: const Text('Received'),
                          ),
                        ),
                      ]),
                    ],
                  ],
                ),
              ),
            );
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                  'Customers pay to your UPI and send the UTR. Check it in '
                  'your bank or UPI app, then confirm.',
                  style: t.bodySmall),
              const SizedBox(height: 12),
              if (all.isEmpty) const EmptyNote('No UPI payments yet.'),
              if (waiting.isNotEmpty) ...[
                Text('Waiting for you (${waiting.length})',
                    style: t.titleSmall),
                const SizedBox(height: 8),
                for (final p in waiting) tile(p),
              ],
              if (done.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('Checked', style: t.titleSmall),
                const SizedBox(height: 8),
                for (final p in done) tile(p),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Caretaker admin: commission owed to the super admin, paid by Razorpay.
class CommissionDueView extends StatefulWidget {
  const CommissionDueView({super.key});

  @override
  State<CommissionDueView> createState() => _CommissionDueViewState();
}

class _CommissionDueViewState extends State<CommissionDueView> {
  final _selected = <int>{};
  bool _paying = false;
  int _version = 0;

  Future<void> _pay(List<CommissionEntry> due) async {
    final ids = _selected.isEmpty ? [for (final c in due) c.id] : [..._selected];
    if (ids.isEmpty) return;
    final api = context.services.commission;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _paying = true);
    try {
      final order = await api.createOrder(ids);
      final result = await RazorpayCheckout.pay(order);
      final msg = await api.verify(
          orderId: result.orderId,
          paymentId: result.paymentId,
          signature: result.signature);
      messenger.showSnackBar(SnackBar(content: Text(msg)));
      _selected.clear();
      if (mounted) setState(() => _version++);
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Payment could not be completed.')));
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final api = context.services.commission;
    return AsyncView<(CommissionSettings, List<CommissionEntry>)>(
      key: ValueKey(_version),
      load: () async => (await api.settings(), await api.due()),
      builder: (context, data, reload) {
        final (settings, rows) = data;
        final due = rows.where((c) => c.isDue).toList();
        double sum(Iterable<CommissionEntry> list) => list.fold(
            0, (a, c) => a + (double.tryParse(c.amount ?? '') ?? 0));
        final toPay = _selected.isEmpty
            ? sum(due)
            : sum(due.where((c) => _selected.contains(c.id)));
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Row(children: [
                AmountTile('Due', Fmt.money(sum(due).toStringAsFixed(2)) ?? '-',
                    color: AppColors.danger),
                const SizedBox(width: 8),
                AmountTile(
                    'Paid',
                    Fmt.money(sum(rows.where((c) => c.status == 'PAID'))
                            .toStringAsFixed(2)) ??
                        '-',
                    color: AppColors.success),
              ]),
              const SizedBox(height: 8),
              Text(
                  'Platform commission: ${settings.carePercent}% of center '
                  'care, ${settings.sellPercent}% of instrument sales, '
                  '${settings.rentPercent}% of instrument rent. It is added '
                  'when you confirm a customer payment.',
                  style: t.bodySmall),
              const SizedBox(height: 12),
              if (due.isNotEmpty)
                FilledButton.icon(
                  onPressed: _paying ? null : () => _pay(due),
                  icon: const Icon(Icons.bolt_rounded),
                  label: Text(_paying
                      ? 'Opening Razorpay…'
                      : 'Pay ${Fmt.money(toPay.toStringAsFixed(2))} with Razorpay'
                          '${_selected.isEmpty ? '' : ' (${_selected.length} selected)'}'),
                ),
              const SizedBox(height: 12),
              if (rows.isEmpty) const EmptyNote('No commission yet.'),
              for (final c in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SimpleCard(
                    padding: const EdgeInsets.fromLTRB(4, 8, 12, 8),
                    child: Row(children: [
                      Checkbox(
                        value: _selected.contains(c.id),
                        onChanged: c.isDue
                            ? (v) => setState(() => v == true
                                ? _selected.add(c.id)
                                : _selected.remove(c.id))
                            : null,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.sourceLabel, style: t.titleSmall),
                            Text(
                                [
                                  if ((c.customerName ?? '').isNotEmpty)
                                    c.customerName!,
                                  if (c.reference.isNotEmpty) c.reference,
                                  '${c.percent ?? '-'}% of ${Fmt.money(c.baseAmount) ?? '-'}',
                                ].join(' - '),
                                style: t.bodySmall),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(Fmt.money(c.amount) ?? '-',
                              style: t.titleSmall),
                          StatusChip(c.status),
                        ],
                      ),
                    ]),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
