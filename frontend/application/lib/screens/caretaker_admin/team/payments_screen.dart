import 'package:flutter/material.dart';

import '../../../models/payouts/payout_model.dart';
import '../../../models/team/team_models.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/helpers.dart';
import '../../../widgets/common/async_view.dart';
import '../../../widgets/common/status_chip.dart';
import '../../../widgets/simple/simple_design.dart' show SimpleCard;
import '../../../widgets/tables/resource_page.dart';
import '../../shared/context_ext.dart';
import '../../shared/payout_resources.dart';
import 'common.dart';

/// Caretaker admin payments:
/// 1. Customers: who paid, for which caretaker, paid / pending / due.
/// 2. Caretakers: payouts given / pending, pay them.
class TeamPaymentsScreen extends StatelessWidget {
  const TeamPaymentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const Material(
            color: AppColors.surface,
            child: TabBar(tabs: [
              Tab(text: 'From customers'),
              Tab(text: 'To caretakers'),
            ]),
          ),
          Expanded(
            child: TabBarView(children: [
              const _CustomerPayments(),
              ResourcePage<PayoutModel>(config: payoutConfig(context)),
            ]),
          ),
        ],
      ),
    );
  }
}

class _CustomerPayments extends StatelessWidget {
  const _CustomerPayments();

  @override
  Widget build(BuildContext context) {
    final api = context.services.team;
    final t = Theme.of(context).textTheme;
    return AsyncView<PaymentsOverview>(
      load: api.paymentsOverview,
      builder: (context, data, reload) => RefreshIndicator(
        onRefresh: reload,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Row(children: [
              AmountTile('Paid', Fmt.money(data.paidAmount) ?? '-', color: AppColors.success),
              const SizedBox(width: 8),
              AmountTile('Pending', Fmt.money(data.pendingAmount) ?? '-', color: AppColors.warning),
              const SizedBox(width: 8),
              AmountTile('Not paid yet', Fmt.money(data.dueAmount) ?? '-', color: AppColors.danger),
            ]),
            const SizedBox(height: 6),
            Text('Pending = payment recorded, waiting for verification. '
                'Not paid yet = customer still has to pay.',
                style: t.bodySmall),
            const SizedBox(height: 12),
            if (data.rows.isEmpty) const EmptyNote('No accepted requests yet.'),
            for (final r in data.rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SimpleCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(children: [
                        Expanded(child: Text(r.customerName, style: t.titleSmall)),
                        StatusChip(r.paymentStatus),
                      ]),
                      InfoLine(Icons.medical_services_outlined,
                          '${r.serviceName} - ${r.patientName} (#${r.careRequestId})'),
                      InfoLine(Icons.badge_outlined,
                          r.caretakers.isEmpty ? 'Caretaker: not assigned yet'
                              : 'Caretaker: ${r.caretakers.join(', ')}'),
                      const SizedBox(height: 8),
                      Row(children: [
                        AmountTile('Total', Fmt.money(r.totalAmount) ?? '-'),
                        const SizedBox(width: 6),
                        AmountTile('Paid', Fmt.money(r.paidAmount) ?? '-', color: AppColors.success),
                        const SizedBox(width: 6),
                        AmountTile('Pending', Fmt.money(r.pendingAmount) ?? '-', color: AppColors.warning),
                        const SizedBox(width: 6),
                        AmountTile('Due', Fmt.money(r.dueAmount) ?? '-', color: AppColors.danger),
                      ]),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
