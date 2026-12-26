import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../models/care_requests/care_request_model.dart';
import '../../models/complaints/complaint_model.dart';
import '../../models/equipment/equipment_request_model.dart';
import '../../models/patients/patient_model.dart';
import '../../models/payments/payment_model.dart';
import '../../models/subscriptions/subscription_models.dart';
import '../../services/app_services.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/navigation/nav_item.dart';
import '../../widgets/simple/motion.dart';
import '../../widgets/simple/showcase_dashboard.dart';
import '../shared/care_request_resources.dart';
import '../shared/context_ext.dart';

class _Data {
  const _Data(this.requests, this.instruments, this.plans, this.payments,
      this.complaints, this.patients);
  final List<CareRequestModel>? requests;
  final List<EquipmentRequestModel>? instruments;
  final List<SubscriptionModel>? plans;
  final List<PaymentModel>? payments;
  final List<ComplaintModel>? complaints;
  final List<PatientModel>? patients;
}

/// Customer home in the showcase style: greeting with "Get Care Now",
/// care request progress, active care plan, payment summary, quick actions
/// and recent requests.
class CustomerDashboardScreen extends StatelessWidget {
  const CustomerDashboardScreen({super.key});

  static const _closed = {'COMPLETED', 'CANCELLED', 'REJECTED'};
  static const _steps = ['Requested', 'Approved', 'Assigned', 'In care', 'Done'];

  static int _stepOf(String status) => switch (status) {
        'PENDING' || 'REVIEWING' => 0,
        'APPROVED' => 1,
        'ASSIGNED' => 2,
        'IN_PROGRESS' => 3,
        'COMPLETED' => 4,
        _ => 0,
      };

  static Future<_Data> _load(AppServices s) async {
    Object? firstError;
    int failCount = 0;

    Future<T?> fetch<T>(Future<T> f) async {
      try {
        return await f;
      } catch (e) {
        firstError ??= e;
        failCount++;
        return null;
      }
    }

    final r = await Future.wait<dynamic>([
      fetch(s.careRequests.mine()),
      fetch(s.equipment.mine()),
      fetch(s.subscriptions.mine()),
      fetch(s.payments.mine()),
      fetch(s.complaints.mine()),
      fetch(s.patients.patients()),
    ]);

    if (failCount == 6) {
      throw firstError ?? Exception('Failed to load dashboard data');
    }

    return _Data(
      r[0] as List<CareRequestModel>?,
      r[1] as List<EquipmentRequestModel>?,
      r[2] as List<SubscriptionModel>?,
      r[3] as List<PaymentModel>?,
      r[4] as List<ComplaintModel>?,
      r[5] as List<PatientModel>?,
    );
  }

  static double _sum(Iterable<PaymentModel> l) =>
      l.fold(0, (s, p) => s + (double.tryParse(p.amount) ?? 0));

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    return AsyncView<_Data>(
      load: () => _load(services),
      builder: (context, d, reload) {
        final t = Theme.of(context).textTheme;
        final requests = d.requests ?? const [];
        final open = requests.where((r) => !_closed.contains(r.status)).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        final latest = [...requests]
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        final tracked = open.isNotEmpty
            ? open.first
            : latest.where((r) => r.status == 'COMPLETED').firstOrNull;
        final payments = d.payments ?? const [];
        final paid = payments.where((p) => p.status == 'SUCCESS').toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        final pending = payments.where((p) => p.status == 'PENDING');
        final plans = d.plans ?? const [];
        final activePlan =
            plans.where((p) => p.status == 'ACTIVE').firstOrNull;
        final lastPaid =
            paid.isEmpty ? 0.0 : double.tryParse(paid.first.amount) ?? 0;

        Future<void> newRequest() async {
          if (await careRequestForm(context)) await reload();
        }

        return ShowPage(
          onRefresh: reload,
          header: ShowHeroHeader(
            subtitle: '',
            cta: 'Get Care Now',
            onCta: newRequest,
          ),
          children: [
            const SizedBox(height: 10),
            ShowCard(
              padding: const EdgeInsets.all(14),
              onTap: tracked == null
                  ? newRequest
                  : () => switchTab(context, '/care-requests'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Your Care Progress',
                      style: t.titleLarge?.copyWith(color: AppColors.text)),
                  if (d.requests == null) ...[
                    const SizedBox(height: 6),
                    Text('Could not load care progress', style: t.bodyMedium),
                  ] else if (tracked == null) ...[
                    const SizedBox(height: 6),
                    Text('No request yet. Tap "Get Care Now" to book care.',
                        style: t.bodyMedium),
                  ] else ...[
                    Text(
                        '${tracked.serviceName} for ${tracked.patientName} - '
                        '${Fmt.date(tracked.preferredDate) ?? '-'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall),
                    const SizedBox(height: 10),
                    ProgressStepper(
                        steps: _steps, current: _stepOf(tracked.status)),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            ShowCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              onTap: () => switchTab(context, '/subscriptions'),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Active Care Plan',
                            style:
                                t.titleLarge?.copyWith(color: AppColors.text)),
                        const SizedBox(height: 2),
                        Text(
                            d.plans == null
                                ? 'Could not load active plan'
                                : activePlan == null
                                    ? 'No active plan - see monthly plans'
                                    : '${activePlan.planName} - till ${Fmt.date(activePlan.endDate) ?? '-'}',
                            style: t.bodyMedium
                                ?.copyWith(color: AppColors.text)),
                      ],
                    ),
                  ),
                  if (activePlan != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primaryDark,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text('Active',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w500)),
                    )
                  else
                    const Icon(Icons.chevron_right_rounded,
                        color: AppColors.text),
                ],
              ),
            ),
            const SizedBox(height: 10),
            if (d.payments == null)
              MoneyTile(
                Icons.error_outline_rounded,
                AppColors.warning,
                'Could not load',
                'Payment details unavailable',
                onTap: () => switchTab(context, '/payments'),
              )
            else if (pending.isNotEmpty)
              AmountDueCard(
                amount: rupees(_sum(pending)),
                caption: pending.length == 1
                    ? null
                    : '${pending.length} payments to make',
                onPay: () => switchTab(context, '/payments'),
              )
            else
              MoneyTile(
                Icons.currency_rupee_rounded,
                AppColors.success,
                paid.isEmpty ? 'No dues' : rupees(lastPaid),
                paid.isEmpty ? 'Nothing to pay' : 'Last payment - no dues',
                onTap: () => switchTab(context, '/payments'),
              ),
            const ShowTitle('Quick Actions', link: null),
            const QuickActionsGrid(columns: 2, [
              QuickItem(Icons.person_add_alt_outlined, 'Add Patient',
                  Accents.blue, path: '/patients'),
              QuickItem(Icons.medical_services_outlined, 'Instruments',
                  Accents.teal, path: '/equipment'),
              QuickItem(Icons.description_outlined, 'Invoices',
                  Accents.violet, path: '/invoices'),
              QuickItem(Icons.report_problem_outlined, 'Complaints',
                  Accents.orange, path: '/complaints'),
              QuickItem(Icons.volunteer_activism_outlined, 'Services',
                  Accents.pink, path: '/services'),
              QuickItem(Icons.star_outline_rounded, 'Rate Care',
                  Accents.amber, path: '/ratings'),
            ]),
            if (d.requests == null) ...[
              const ShowTitle('My Requests', path: '/care-requests'),
              const RecentRequestsCard(
                path: '/care-requests',
                emptyText: 'Could not load care requests',
                rows: [],
              ),
            ] else if (latest.isNotEmpty) ...[
              const ShowTitle('My Requests', path: '/care-requests'),
              RecentRequestsCard(
                path: '/care-requests',
                rows: [
                  for (final r in latest.take(3))
                    RecentRow(
                      patient: r.patientName,
                      service: r.serviceName,
                      status: r.status,
                      date: Fmt.date(r.preferredDate),
                    ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}
