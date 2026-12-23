import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../models/payouts/payout_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../utils/json.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/simple/simple_design.dart' show SimpleCard;
import '../../widgets/simple/simple_list.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import 'context_ext.dart';

/// upi://pay link for a UPI id (same format the backend sends).
String upiPayLink(String vpa, String name, {String? amount, String? note}) {
  final q = <String, String>{
    'pa': vpa,
    'pn': name,
    if (amount != null && amount.isNotEmpty) 'am': amount,
    'cu': 'INR',
    if (note != null && note.isNotEmpty) 'tn': note,
  };
  return Uri(scheme: 'upi', host: 'pay', queryParameters: q).toString();
}

/// QR code that any UPI app (GPay, PhonePe, Paytm, BHIM) can scan.
class UpiQrCard extends StatelessWidget {
  const UpiQrCard({
    super.key,
    required this.link,
    required this.upiId,
    this.title,
    this.amount,
    this.size = 200,
  });

  final String link;
  final String upiId;
  final String? title;
  final String? amount;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SimpleCard(
      child: Column(
        children: [
          if (title != null) Text(title!, style: t.titleSmall),
          if (amount != null)
            Text(Fmt.money(amount) ?? amount!,
                style: t.headlineSmall?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: QrImageView(
              data: link,
              size: size,
              backgroundColor: Colors.white,
              eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square, color: AppColors.primaryDeep),
              dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: AppColors.primaryDeep),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.qr_code_2_rounded,
                  size: 18, color: AppColors.textMuted),
              const SizedBox(width: 6),
              Flexible(
                child: Text(upiId,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
              ),
              IconButton(
                tooltip: tr('Copy UPI ID'),
                icon: const Icon(Icons.copy_rounded, size: 18),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: upiId));
                  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                      const SnackBar(content: Text('UPI ID copied')));
                },
              ),
            ],
          ),
          Text('Scan with any UPI app', style: t.bodySmall),
        ],
      ),
    );
  }
}

/// Admin pays one payout: QR / UPI app / RazorpayX, then it is marked paid.
/// Returns true when something changed.
Future<bool> showPayCaretakerSheet(BuildContext context, PayoutModel p) async {
  final changed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _PaySheet(p),
  );
  return changed ?? false;
}

class _PaySheet extends StatefulWidget {
  const _PaySheet(this.p);
  final PayoutModel p;

  @override
  State<_PaySheet> createState() => _PaySheetState();
}

class _PaySheetState extends State<_PaySheet> {
  bool _busy = false;
  bool _openedUpi = false;

  PayoutModel get p => widget.p;

  void _snack(String text) =>
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(text)));

  Future<void> _openUpiApp() async {
    final link = p.upiLink;
    if (link == null) return;
    final ok = await launchUrl(Uri.parse(link),
        mode: LaunchMode.externalApplication);
    if (!mounted) return;
    if (ok) {
      setState(() => _openedUpi = true);
    } else {
      _snack('No UPI app found. Scan the QR from another phone.');
    }
  }

  Future<void> _razorpayX() async {
    setState(() => _busy = true);
    try {
      final msg = await context.services.payouts.payWithRazorpayX(p.id);
      if (!mounted) return;
      _snack(msg);
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) _snack(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _markPaid() async {
    final api = context.services.payouts;
    final done = await showAppForm(
      context,
      title: 'Mark as paid',
      submitLabel: 'Mark paid',
      fields: [
        FormFieldSpec('payment_reference', 'UTR / transaction ID',
            required: true,
            helper: 'Shown in your UPI app after the payment.'),
        FormFieldSpec('payment_method', 'Paid by',
            type: FieldType.dropdown,
            required: true,
            initial: 'UPI',
            options: const [
              Option('UPI', 'UPI (QR / UPI app)'),
              Option('BANK', 'Bank transfer'),
              Option('CASH', 'Cash'),
            ]),
      ],
      onSubmit: (v, _) => api.markPaid(p.id,
          reference: '${v['payment_reference'] ?? ''}'.trim(),
          method: v['payment_method']?.toString()),
    );
    if (done && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final name = p.caretakerName ?? p.caretakerEmail;
    final bank = p.bank;
    Widget row(String label, String? value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            SizedBox(width: 110, child: Text(label, style: t.bodySmall)),
            Expanded(child: Text(Fmt.text(value), style: t.bodyMedium)),
          ]),
        );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(trArgs('Pay {0}', [name]), style: t.titleLarge),
          Text(p.description ?? '', style: t.bodySmall),
          const SizedBox(height: 12),
          if (p.upiLink != null && p.upiId != null)
            UpiQrCard(
              link: p.upiLink!,
              upiId: p.upiId!,
              amount: p.amount,
              size: 190,
            )
          else
            SimpleCard(
              color: AppColors.warningBg,
              child: Text(
                  '$name has not added a UPI ID yet. Pay to the bank account '
                  'below, or ask them to add a UPI ID in their profile.',
                  style: t.bodyMedium),
            ),
          if (bank.isNotEmpty) ...[
            const SizedBox(height: 12),
            SimpleCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Bank account', style: t.titleSmall),
                  const SizedBox(height: 6),
                  row('Name', asStringOrNull(bank['holder'])),
                  row('Bank', asStringOrNull(bank['bank_name'])),
                  row('Account no.', asStringOrNull(bank['account_number'])),
                  row('IFSC', asStringOrNull(bank['ifsc'])),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (p.upiLink != null)
            FilledButton.icon(
              onPressed: _busy ? null : _openUpiApp,
              icon: const Icon(Icons.open_in_new_rounded),
              label: const Text('Pay with UPI app on this phone'),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _busy ? null : _razorpayX,
            icon: const Icon(Icons.bolt_rounded),
            label: const Text('Pay with Razorpay (RazorpayX)'),
          ),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            onPressed: _busy ? null : _markPaid,
            icon: const Icon(Icons.check_circle_outline),
            label: Text(_openedUpi
                ? 'Payment done? Mark as paid'
                : 'Already paid? Mark as paid'),
          ),
          const SizedBox(height: 10),
          Text(
              'After paying by QR or UPI app, enter the UTR so the caretaker '
              'sees it as Paid. RazorpayX payments are marked Paid '
              'automatically once processed.',
              style: t.bodySmall),
        ],
      ),
    );
  }
}

/// One payout row (admin and caretaker).
class PayoutTile extends StatelessWidget {
  const PayoutTile(this.p, {super.key, this.onTap, this.trailing});

  final PayoutModel p;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final status = p.isRequested ? 'REQUESTED' : p.status;
    final when = p.status == 'PAID'
        ? 'Paid ${Fmt.date(p.paidAt) ?? ''}'
        : p.isRequested
            ? 'Requested ${Fmt.date(p.requestedAt) ?? ''}'
            : 'Added ${Fmt.date(p.createdAt) ?? ''}';
    return SimpleRecordCard(
      title: Fmt.money(p.amount) ?? p.amount,
      subtitle: [p.description, p.patientName]
          .whereType<String>()
          .where((x) => x.isNotEmpty)
          .join(' - '),
      status: status,
      icon: Icons.currency_rupee_rounded,
      facts: [
        MapEntry('Date', when),
        if ((p.paymentReference ?? '').isNotEmpty)
          MapEntry('UTR / Ref', p.paymentReference!),
        if ((p.gatewayStatus ?? '').isNotEmpty && p.status != 'PAID')
          MapEntry('Razorpay', Fmt.label(p.gatewayStatus)),
      ],
      trailing: trailing,
      onTap: onTap,
    );
  }
}

/// Admin: caretaker-wise paid / to pay / requested, and pay each one.
class TeamPayoutsView extends StatefulWidget {
  const TeamPayoutsView({super.key});

  @override
  State<TeamPayoutsView> createState() => _TeamPayoutsViewState();
}

class _TeamPayoutsViewState extends State<TeamPayoutsView> {
  final _search = TextEditingController();
  String _filter = 'ALL';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  static const _filters = {
    'TO_PAY': 'Has amount to pay',
    'REQUESTED': 'Payment requested',
    'PAID': 'Fully paid',
  };

  @override
  Widget build(BuildContext context) {
    final api = context.services.payouts;
    return AsyncView<(PayoutSummary, List<CaretakerPayTotals>)>(
      load: api.byCaretaker,
      builder: (context, data, reload) {
        final (summary, rows) = data;
        final q = _search.text.trim().toLowerCase();
        final shown = rows.where((r) {
          if (q.isNotEmpty &&
              !'${r.name} ${r.employeeCode}'.toLowerCase().contains(q)) {
            return false;
          }
          return switch (_filter) {
            'TO_PAY' => r.pendingCount > 0,
            'REQUESTED' => r.requestedCount > 0,
            'PAID' => r.pendingCount == 0 && r.paidCount > 0,
            _ => true,
          };
        }).toList();
        final keys = _filters.keys.toList();
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              CountRow([
                CountItem('Paid', Fmt.money(summary.paidAmount) ?? '-',
                    color: AppColors.success),
                CountItem('To pay', Fmt.money(summary.pendingAmount) ?? '-',
                    color: AppColors.warning),
                CountItem('Requested',
                    Fmt.money(summary.requestedAmount) ?? '-',
                    color: AppColors.danger),
              ]),
              const SizedBox(height: 12),
              FilterSearchBar(
                controller: _search,
                onSearch: (_) => setState(() {}),
                hint: 'Search caretaker',
                onRefresh: reload,
                activeLabel: _filter == 'ALL' ? null : _filters[_filter],
                choices: [
                  for (final k in keys)
                    FilterChoice(_filters[k]!, selected: _filter == k),
                ],
                onPick: (i) =>
                    setState(() => _filter = i < 0 ? 'ALL' : keys[i]),
              ),
              const SizedBox(height: 14),
              if (shown.isEmpty)
                const EmptyCard('No caretakers to show.',
                    icon: Icons.groups_outlined),
              for (final r in shown)
                SimpleRecordCard(
                  title: r.name,
                  subtitle: [
                    r.employeeCode,
                    r.upiId ?? (r.hasBank ? 'Bank account added' : 'No UPI / bank yet'),
                  ].where((x) => x.isNotEmpty).join(' - '),
                  status: r.requestedCount > 0
                      ? 'REQUESTED'
                      : (r.pendingCount > 0 ? 'PENDING' : null),
                  icon: Icons.person_outline,
                  facts: [
                    MapEntry('Paid', Fmt.money(r.paidAmount) ?? '-'),
                    MapEntry('To pay', Fmt.money(r.pendingAmount) ?? '-'),
                    MapEntry('Requested', Fmt.money(r.requestedAmount) ?? '-'),
                  ],
                  onTap: () async {
                    await Navigator.push<void>(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => CaretakerPayoutsPage(totals: r),
                      ),
                    );
                    reload();
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Admin: payments of one caretaker, with Pay buttons.
class CaretakerPayoutsPage extends StatefulWidget {
  const CaretakerPayoutsPage({super.key, required this.totals});

  final CaretakerPayTotals totals;

  @override
  State<CaretakerPayoutsPage> createState() => _CaretakerPayoutsPageState();
}

class _CaretakerPayoutsPageState extends State<CaretakerPayoutsPage> {
  int _version = 0;

  Future<void> _add() async {
    final api = context.services.payouts;
    final done = await showAppForm(
      context,
      title: 'Add payment',
      fields: const [
        FormFieldSpec('amount', 'Amount', type: FieldType.decimal, required: true),
        FormFieldSpec('description', 'For (bonus, extra visit ...)'),
      ],
      onSubmit: (v, _) => api.create(
          caretakerUserId: widget.totals.caretaker,
          amount: v['amount'] ?? '',
          description: v['description']?.toString()),
    );
    if (done && mounted) setState(() => _version++);
  }

  @override
  Widget build(BuildContext context) {
    final api = context.services.payouts;
    final r = widget.totals;
    return Scaffold(
      appBar: AppBar(title: Text(r.name)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: const Text('Add payment'),
      ),
      body: AsyncView<PayoutSummary>(
        key: ValueKey(_version),
        load: () => api.forCaretaker(r.caretaker),
        builder: (context, data, reload) {
          final items = [...data.items]..sort((a, b) {
              int rank(PayoutModel p) =>
                  p.isRequested ? 0 : (p.status == 'PENDING' ? 1 : 2);
              final c = rank(a).compareTo(rank(b));
              return c != 0 ? c : b.createdAt.compareTo(a.createdAt);
            });
          return RefreshIndicator(
            onRefresh: reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                CountRow([
                  CountItem('Paid', Fmt.money(data.paidAmount) ?? '-',
                      color: AppColors.success),
                  CountItem('To pay', Fmt.money(data.pendingAmount) ?? '-',
                      color: AppColors.warning),
                  CountItem('Requested',
                      Fmt.money(data.requestedAmount) ?? '-',
                      color: AppColors.danger),
                ]),
                const SizedBox(height: 14),
                if (items.isEmpty)
                  const EmptyCard('No payments yet.',
                      icon: Icons.account_balance_wallet_outlined),
                for (final p in items)
                  PayoutTile(
                    p,
                    onTap: p.status != 'PENDING'
                        ? null
                        : () async {
                            if (await showPayCaretakerSheet(context, p)) {
                              reload();
                            }
                          },
                    trailing: p.status != 'PENDING'
                        ? null
                        : Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: (p.razorpayPayoutId ?? '').isNotEmpty
                                ? IconButton(
                                    tooltip: tr('Check Razorpay status'),
                                    icon: const Icon(Icons.sync_rounded),
                                    onPressed: () async {
                                      if (await runAction(
                                          context,
                                          () => api
                                              .refreshRazorpayX(p.id))) {
                                        reload();
                                      }
                                    },
                                  )
                                : const Icon(Icons.chevron_right_rounded,
                                    color: AppColors.textMuted),
                          ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Caretaker: own payments, request payment, own UPI QR.
class MyPayoutsView extends StatefulWidget {
  const MyPayoutsView({super.key});

  @override
  State<MyPayoutsView> createState() => _MyPayoutsViewState();
}

class _MyPayoutsViewState extends State<MyPayoutsView> {
  String _filter = 'ALL';
  static const _labels = {
    'PENDING': 'To receive',
    'REQUESTED': 'Requested',
    'PAID': 'Paid',
  };

  @override
  Widget build(BuildContext context) {
    final api = context.services.payouts;
    final t = Theme.of(context).textTheme;
    return AsyncView<PayoutSummary>(
      load: api.mine,
      builder: (context, data, reload) {
        final notRequested =
            data.items.where((p) => p.status == 'PENDING' && !p.isRequested);
        final items = data.items.where((p) {
          return switch (_filter) {
            'PENDING' => p.status == 'PENDING',
            'REQUESTED' => p.isRequested,
            'PAID' => p.status == 'PAID',
            _ => true,
          };
        }).toList();
        final keys = _labels.keys.toList();
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              CountRow([
                CountItem('Received', Fmt.money(data.paidAmount) ?? '-',
                    color: AppColors.success),
                CountItem('To receive', Fmt.money(data.pendingAmount) ?? '-',
                    color: AppColors.warning),
                CountItem('Requested',
                    Fmt.money(data.requestedAmount) ?? '-',
                    color: AppColors.info),
              ]),
              const SizedBox(height: 12),
              SimpleCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Ask your admin for payment', style: t.titleSmall),
                    const SizedBox(height: 4),
                    Text(
                        notRequested.isEmpty
                            ? 'Nothing new to request. Completed jobs add a payment here.'
                            : '${notRequested.length} payment(s) of '
                                '${Fmt.money(notRequested.fold<double>(0, (s, p) => s + (double.tryParse(p.amount) ?? 0)).toStringAsFixed(2))} '
                                'can be requested.',
                        style: t.bodySmall),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: notRequested.isEmpty
                          ? null
                          : () async {
                              if (await runAction(context, () => api.request())) {
                                reload();
                              }
                            },
                      icon: const Icon(Icons.send_rounded),
                      label: const Text('Request payment'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FilterSearchBar(
                activeLabel: _filter == 'ALL' ? null : _labels[_filter],
                choices: [
                  for (final k in keys)
                    FilterChoice(_labels[k]!, selected: _filter == k),
                ],
                onPick: (i) =>
                    setState(() => _filter = i < 0 ? 'ALL' : keys[i]),
              ),
              const SizedBox(height: 12),
              if (items.isEmpty)
                const EmptyCard('No payments yet.',
                    icon: Icons.account_balance_wallet_outlined),
              for (final p in items) PayoutTile(p),
            ],
          ),
        );
      },
    );
  }
}
