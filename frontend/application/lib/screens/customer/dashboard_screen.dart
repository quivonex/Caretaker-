import 'package:flutter/material.dart';

import '../../models/care_requests/care_request_model.dart';
import '../../models/complaints/complaint_model.dart';
import '../../models/equipment/equipment_request_model.dart';
import '../../models/invoices/invoice_model.dart';
import '../../models/payments/payment_model.dart';
import '../../models/subscriptions/subscription_models.dart';
import '../../services/app_services.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/cards/dashboard_view.dart';
import '../../widgets/cards/stat_card.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/navigation/nav_item.dart';
import '../../widgets/simple/simple_design.dart'
    show SimpleCard, SimpleSectionTitle;
import '../shared/care_request_resources.dart';
import '../shared/context_ext.dart';
import '../shared/equipment_resources.dart';

/// Customer home: the four things a customer does most, a short
/// overview and the latest requests.
class CustomerDashboardScreen extends StatelessWidget {
  const CustomerDashboardScreen({super.key});

  static const _closed = {'COMPLETED', 'CANCELLED', 'REJECTED'};

  Future<DashboardData> _load(AppServices s) async {
    final results = await Future.wait<dynamic>([
      s.careRequests.mine(),
      s.equipment.mine(),
      s.subscriptions.mine(),
      s.payments.mine(),
      s.invoices.mine(),
      s.complaints.mine(),
    ]);
    final requests = results[0] as List<CareRequestModel>;
    final instruments = results[1] as List<EquipmentRequestModel>;
    final plans = results[2] as List<SubscriptionModel>;
    final payments = results[3] as List<PaymentModel>;
    final invoices = results[4] as List<InvoiceModel>;
    final complaints = results[5] as List<ComplaintModel>;

    final activePlan = plans.where((p) => p.status == 'ACTIVE').firstOrNull;
    final pending = payments.where((p) => p.status == 'PENDING').length;
    final payableInstruments = instruments.where((e) => e.canPay).length;

    return DashboardData(
      highlight: activePlan != null
          ? Stat('Active plan: ${activePlan.planName}',
              'Valid until ${Fmt.date(activePlan.endDate) ?? '-'}',
              Icons.workspace_premium_outlined,
              path: '/subscriptions')
          : const Stat('No active plan',
              'See the subscription plans and buy one in a tap.',
              Icons.workspace_premium_outlined,
              path: '/subscriptions'),
      stats: [
        Stat('Open caretaker requests',
            '${requests.where((r) => !_closed.contains(r.status)).length}',
            Icons.assignment_outlined,
            path: '/care-requests'),
        Stat(
            'Instrument requests',
            '${instruments.where((e) => !const {'RETURNED', 'CANCELLED', 'REJECTED'}.contains(e.status)).length}',
            Icons.medical_services_outlined,
            path: '/equipment'),
        Stat('Pending payments', '${pending + payableInstruments}',
            Icons.payments_outlined,
            path: '/payments'),
        Stat('Invoices', '${invoices.length}', Icons.receipt_long_outlined,
            path: '/invoices'),
        Stat(
            'Open complaints',
            '${complaints.where((c) => !const {'RESOLVED', 'CLOSED', 'REJECTED'}.contains(c.status)).length}',
            Icons.report_problem_outlined,
            path: '/complaints'),
        Stat('Payments made',
            '${payments.where((p) => p.status == 'SUCCESS').length}',
            Icons.check_circle_outline,
            path: '/payments'),
      ],
      top: const [_QuickActions()],
      extra: [
        SimpleSectionTitle('Latest caretaker requests',
            trailing: requests.isEmpty
                ? null
                : Builder(
                    builder: (context) => TextButton(
                      onPressed: () => goTo(context, '/care-requests'),
                      child: const Text('See all'),
                    ),
                  )),
        if (requests.isEmpty)
          const SimpleCard(
            child: Text('No requests yet. Tap "Request caretaker" above to '
                'send your first request.'),
          ),
        for (final r in requests.take(3))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Builder(
              builder: (context) => SimpleCard(
                onTap: () => goTo(context, '/care-requests'),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.serviceName,
                              style: Theme.of(context).textTheme.titleSmall),
                          const SizedBox(height: 2),
                          Text(
                              '${r.patientName} - ${Fmt.date(r.preferredDate) ?? '-'}'
                              ' - ${r.durationDays} day(s)',
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                    StatusChip(r.status),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    return DashboardView(
      chip: 'My care',
      title: 'How can we help today?',
      load: () => _load(services),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    final actions = <(IconData, String, Future<void> Function())>[
      (
        Icons.person_add_alt_1_outlined,
        'Request caretaker',
        () async {
          await careRequestForm(context);
        }
      ),
      (
        Icons.medical_services_outlined,
        'Request instrument',
        () async {
          await equipmentRequestForm(context);
        }
      ),
      (
        Icons.workspace_premium_outlined,
        'Buy a plan',
        () => goTo(context, '/subscriptions')
      ),
      (Icons.payments_outlined, 'Pay & invoices', () => goTo(context, '/payments')),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SimpleSectionTitle('Quick actions'),
        LayoutBuilder(builder: (context, c) {
          const gap = 10.0;
          final width = (c.maxWidth - gap) / 2;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final a in actions)
                SizedBox(
                  width: width,
                  child: SimpleCard(
                    onTap: a.$3,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 16),
                    child: Row(
                      children: [
                        Icon(a.$1, color: AppColors.primary, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(a.$2,
                              style: Theme.of(context).textTheme.labelLarge),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        }),
      ],
    );
  }
}
