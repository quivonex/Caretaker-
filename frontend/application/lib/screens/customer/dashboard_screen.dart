import 'package:flutter/material.dart';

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
import '../../widgets/simple/showcase_dashboard.dart';
import '../shared/care_request_resources.dart';
import '../shared/context_ext.dart';

class _Data {
  const _Data(this.requests, this.instruments, this.plans, this.payments,
      this.complaints, this.patients);
  final List<CareRequestModel> requests;
  final List<EquipmentRequestModel> instruments;
  final List<SubscriptionModel> plans;
  final List<PaymentModel> payments;
  final List<ComplaintModel> complaints;
  final List<PatientModel> patients;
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
    Future<T> safe<T>(Future<T> f, T fallback) async {
      try {
        return await f;
      } catch (_) {
        return fallback;
      }
    }

    final r = await Future.wait<dynamic>([
      safe(s.careRequests.mine(), const <CareRequestModel>[]),
      safe(s.equipment.mine(), const <EquipmentRequestModel>[]),
      safe(s.subscriptions.mine(), const <SubscriptionModel>[]),
      safe(s.payments.mine(), const <PaymentModel>[]),
      safe(s.complaints.mine(), const <ComplaintModel>[]),
      safe(s.patients.patients(), const <PatientModel>[]),
    ]);
    return _Data(
      r[0] as List<CareRequestModel>,
      r[1] as List<EquipmentRequestModel>,
      r[2] as List<SubscriptionModel>,
      r[3] as List<PaymentModel>,
      r[4] as List<ComplaintModel>,
      r[5] as List<PatientModel>,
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
        final open = d.requests.where((r) => !_closed.contains(r.status)).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        final latest = [...d.requests]
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        final tracked = open.isNotEmpty
            ? open.first
            : latest.where((r) => r.status == 'COMPLETED').firstOrNull;
        final paid = d.payments.where((p) => p.status == 'SUCCESS').toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        final pending = d.payments.where((p) => p.status == 'PENDING');
        final activePlan =
            d.plans.where((p) => p.status == 'ACTIVE').firstOrNull;
        final lastPaid =
            paid.isEmpty ? 0.0 : double.tryParse(paid.first.amount) ?? 0;

        Future<void> newRequest() async {
          if (await careRequestForm(context)) await reload();
        }

        return ShowPage(
          onRefresh: reload,
          header: ShowHeroHeader(
            subtitle: 'Your Health, Our Priority',
            cta: 'Get Care Now',
            onCta: newRequest,
            picture: const CareHomePicture(),
          ),
          children: [
            const SizedBox(height: 4),
            ShowTitle('Your Care Request Progress',
                link: tracked == null ? null : 'View all',
                path: '/care-requests'),
            ShowCard(
              onTap: tracked == null
                  ? newRequest
                  : () => switchTab(context, '/care-requests'),
              child: tracked == null
                  ? Row(
                      children: [
                        const Icon(Icons.add_circle_outline_rounded,
                            color: AppColors.primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                              'No request yet. Tap "Get Care Now" to book care.',
                              style: t.bodyMedium),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(tracked.serviceName,
                            style: t.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w800)),
                        Text(
                            'For ${tracked.patientName} - '
                            '${Fmt.date(tracked.preferredDate) ?? '-'}',
                            style: t.bodySmall),
                        const SizedBox(height: 14),
                        ProgressStepper(
                            steps: _steps, current: _stepOf(tracked.status)),
                      ],
                    ),
            ),
            ShowTitle('Active Care Plan',
                link: activePlan == null ? 'View plans' : 'View Details',
                path: '/subscriptions'),
            ShowCard(
              onTap: () => switchTab(context, '/subscriptions'),
              child: Row(
                children: [
                  Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      color: AppColors.tonal,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                        activePlan == null
                            ? Icons.workspace_premium_outlined
                            : Icons.elderly_rounded,
                        size: 34,
                        color: AppColors.primaryDark),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(activePlan?.planName ?? 'No active plan',
                            style: t.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text(
                            activePlan == null
                                ? 'Save more with a monthly care plan.'
                                : 'Valid till: ${Fmt.date(activePlan.endDate) ?? '-'}',
                            style: t.bodySmall),
                        if (activePlan != null) ...[
                          const SizedBox(height: 6),
                          const ShowPill('Active',
                              color: AppColors.success, outlined: false),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const ShowTitle('Payment Summary', path: '/payments'),
            Row(
              children: [
                Expanded(
                  child: MoneyTile(
                    Icons.currency_rupee_rounded,
                    AppColors.orangeAccent,
                    paid.isEmpty ? '-' : rupees(lastPaid),
                    'Last Payment',
                    onTap: () => switchTab(context, '/payments'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: MoneyTile(
                    Icons.event_note_rounded,
                    AppColors.info,
                    pending.isEmpty ? 'No dues' : rupees(_sum(pending)),
                    pending.isEmpty ? 'Next Due' : '${pending.length} to pay',
                    onTap: () => switchTab(context, '/payments'),
                  ),
                ),
              ],
            ),
            const ShowTitle('Quick Actions', link: null),
            const QuickActionsGrid([
              QuickItem(Icons.groups_rounded, 'Patients', AppColors.primary,
                  path: '/patients'),
              QuickItem(Icons.favorite_rounded, 'Services', AppColors.info,
                  path: '/services'),
              QuickItem(Icons.medical_services_rounded, 'Equipment',
                  AppColors.primary, path: '/equipment'),
              QuickItem(Icons.receipt_long_rounded, 'Invoices',
                  AppColors.info, path: '/invoices'),
              QuickItem(Icons.star_rounded, 'Ratings', AppColors.orangeAccent,
                  path: '/ratings'),
              QuickItem(Icons.support_agent_rounded, 'Complaints',
                  AppColors.primaryDark, path: '/complaints'),
            ]),
            if (latest.isNotEmpty) ...[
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
