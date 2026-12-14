import 'package:flutter/material.dart';

import '../../models/payouts/payout_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/simple/simple_design.dart'
    show SimpleCard, SimpleSectionTitle;
import '../shared/context_ext.dart';

/// Caretaker: how much is pending and how much has been paid.
class CaretakerPayoutsScreen extends StatefulWidget {
  const CaretakerPayoutsScreen({super.key});

  @override
  State<CaretakerPayoutsScreen> createState() => _CaretakerPayoutsScreenState();
}

class _CaretakerPayoutsScreenState extends State<CaretakerPayoutsScreen> {
  String _filter = 'ALL';

  @override
  Widget build(BuildContext context) {
    final api = context.services.payouts;
    final t = Theme.of(context).textTheme;
    return AsyncView<PayoutSummary>(
      load: api.mine,
      builder: (context, data, reload) {
        final items = _filter == 'ALL'
            ? data.items
            : data.items.where((p) => p.status == _filter).toList();
        Widget tile(String label, String amount, int count, Color color) =>
            Expanded(
              child: SimpleCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: t.bodySmall),
                    const SizedBox(height: 6),
                    Text(Fmt.money(amount) ?? '-',
                        style: t.titleLarge?.copyWith(
                            color: color, fontWeight: FontWeight.w700)),
                    Text('$count payment(s)', style: t.bodySmall),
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
              Row(
                children: [
                  tile('Pending', data.pendingAmount, data.pendingCount,
                      AppColors.warning),
                  const SizedBox(width: 10),
                  tile('Paid', data.paidAmount, data.paidCount,
                      AppColors.success),
                ],
              ),
              const SimpleSectionTitle('Payments'),
              Wrap(
                spacing: 8,
                children: [
                  for (final f in const ['ALL', 'PENDING', 'PAID'])
                    ChoiceChip(
                      label: Text(f == 'ALL' ? 'All' : Fmt.label(f)),
                      selected: _filter == f,
                      onSelected: (_) => setState(() => _filter = f),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (items.isEmpty)
                const SimpleCard(
                    child: Text('No payments yet. A payment is added when you '
                        'complete a job.')),
              for (final p in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SimpleCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(Fmt.money(p.amount) ?? '-',
                                  style: t.titleSmall),
                              Text(
                                  [
                                    p.description,
                                    p.patientName,
                                    if (p.status == 'PAID')
                                      'Paid ${Fmt.date(p.paidAt) ?? ''}'
                                    else
                                      'Added ${Fmt.date(p.createdAt) ?? ''}',
                                    if ((p.paymentReference ?? '').isNotEmpty)
                                      'Ref ${p.paymentReference}',
                                  ].whereType<String>().where((x) => x.isNotEmpty).join(' - '),
                                  style: t.bodySmall),
                            ],
                          ),
                        ),
                        StatusChip(p.status),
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
}
