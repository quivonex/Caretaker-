import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../models/payments/payment_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/simple/simple_design.dart' show SimpleCard;
import '../../widgets/simple/simple_list.dart';
import '../../widgets/tables/resource_detail.dart';
import '../shared/context_ext.dart';
import '../shared/invoice_resources.dart';
import '../shared/payment_resources.dart';

/// Customer payments: total paid / pending, then each payment with its
/// purpose, method and a Pay now button when it is still pending.
class CustomerPaymentsScreen extends StatefulWidget {
  const CustomerPaymentsScreen({super.key});

  @override
  State<CustomerPaymentsScreen> createState() => _CustomerPaymentsScreenState();
}

class _CustomerPaymentsScreenState extends State<CustomerPaymentsScreen> {
  final _search = TextEditingController();
  String? _status;
  static const _statuses = ['SUCCESS', 'PENDING', 'FAILED', 'REFUNDED'];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  static double _sum(Iterable<PaymentModel> list) =>
      list.fold(0, (s, p) => s + (double.tryParse(p.amount) ?? 0));

  static IconData _icon(PaymentModel p) {
    if (p.subscriptionId != null) return Icons.workspace_premium_outlined;
    if (p.equipmentRequestId != null) return Icons.medical_services_outlined;
    return Icons.volunteer_activism_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final api = context.services.payments;
    final t = Theme.of(context).textTheme;
    return AsyncView<List<PaymentModel>>(
      load: api.mine,
      builder: (context, all, reload) {
        final items = [...all]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        final paid = items.where((p) => p.status == 'SUCCESS');
        final pending = items.where((p) => p.status == 'PENDING' || p.status == 'FAILED');
        final q = _search.text.trim().toLowerCase();
        final shown = items.where((p) {
          if (_status != null && p.status != _status) return false;
          if (q.isEmpty) return true;
          return '${paymentPurpose(p)} ${p.amount} ${p.paymentMethod}'
              .toLowerCase()
              .contains(q);
        }).toList();
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: const LinearGradient(
                    colors: [AppColors.primaryDeep, AppColors.primary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total paid',
                        style: t.bodySmall?.copyWith(color: Colors.white70)),
                    const SizedBox(height: 4),
                    Text(Fmt.money(_sum(paid).toStringAsFixed(2)) ?? '',
                        style: t.headlineMedium?.copyWith(
                            color: Colors.white, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _pill('${paid.length} paid', Icons.check_circle_rounded),
                        const SizedBox(width: 8),
                        _pill(
                            '${pending.length} to pay - ${Fmt.money(_sum(pending).toStringAsFixed(2))}',
                            Icons.schedule_rounded),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FilterSearchBar(
                controller: _search,
                onSearch: (_) => setState(() {}),
                hint: 'Search payments',
                onRefresh: reload,
                activeLabel: _status == null
                    ? null
                    : (_status == 'SUCCESS' ? 'Paid' : Fmt.label(_status)),
                choices: [
                  for (final s in _statuses)
                    FilterChoice(s == 'SUCCESS' ? 'Paid' : Fmt.label(s),
                        selected: _status == s),
                ],
                onPick: (i) =>
                    setState(() => _status = i < 0 ? null : _statuses[i]),
              ),
              const SizedBox(height: 14),
              if (shown.isEmpty)
                const EmptyCard(
                    'No payments yet. Pay from a care request, a plan or an '
                    'approved instrument request.',
                    icon: Icons.payments_outlined),
              for (final p in shown)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SimpleCard(
                    padding: const EdgeInsets.all(14),
                    onTap: () async {
                      final changed = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute<bool>(
                          builder: (_) => ResourceDetailScreen<PaymentModel>(
                              config: paymentConfig(context), item: p),
                        ),
                      );
                      if (changed == true) await reload();
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.tonal,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(_icon(p), color: AppColors.primary),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(paymentPurpose(p),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: t.titleSmall?.copyWith(
                                          fontWeight: FontWeight.w600)),
                                  Text(
                                      '${Fmt.label(p.paymentMethod)} - ${Fmt.date(p.createdAt) ?? ''}',
                                      style: t.bodySmall),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(Fmt.money(p.amount) ?? '',
                                    style: t.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700)),
                                const SizedBox(height: 4),
                                StatusChip(p.status == 'SUCCESS' ? 'PAID' : p.status),
                              ],
                            ),
                          ],
                        ),
                        if (p.status == 'PENDING' || p.status == 'FAILED') ...[
                          const SizedBox(height: 10),
                          FilledButton.icon(
                            onPressed: () async {
                              if (await payOnline(context,
                                  careRequestId: p.careRequestId,
                                  subscriptionId: p.subscriptionId,
                                  equipmentRequestId: p.equipmentRequestId)) {
                                await reload();
                              }
                            },
                            icon: const Icon(Icons.bolt_rounded),
                            label: const Text('Pay now'),
                          ),
                        ] else if (p.invoiceId != null) ...[
                          const SizedBox(height: 6),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: () =>
                                  downloadInvoice(context, p.invoiceId!),
                              icon: const Icon(Icons.download_rounded, size: 18),
                              label: const Text('Invoice'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _pill(String text, IconData icon) => Flexible(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .15),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: Colors.white),
              const SizedBox(width: 6),
              Flexible(
                child: Text(text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 12)),
              ),
            ],
          ),
        ),
      );
}
