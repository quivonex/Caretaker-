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
import '../../widgets/common/status_chip.dart';
import '../../widgets/navigation/nav_item.dart';
import '../../widgets/simple/advanced_dashboard.dart';
import '../../widgets/simple/dashboard_blocks.dart' show StepTracker;
import '../../widgets/simple/simple_design.dart' show ActivityTile, SimpleCard;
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

/// Customer home: ask for care, where my request is, my plan, money and
/// the family's account at a glance.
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
        final done = d.requests.where((r) => r.status == 'COMPLETED').length;
        final paid = d.payments.where((p) => p.status == 'SUCCESS');
        final pending = d.payments.where((p) => p.status == 'PENDING');
        final openComplaints = d.complaints
            .where((c) =>
                !const {'RESOLVED', 'CLOSED', 'REJECTED'}.contains(c.status))
            .length;
        final activePlan =
            d.plans.where((p) => p.status == 'ACTIVE').firstOrNull;
        final latest = [...d.requests]
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        final activeInstruments = d.instruments
            .where((e) =>
                !const {'RETURNED', 'CANCELLED', 'REJECTED'}.contains(e.status))
            .length;

        int? daysLeft;
        double planUsed = 0;
        if (activePlan != null) {
          final start = DateTime.tryParse(activePlan.startDate ?? '');
          final end = DateTime.tryParse(activePlan.endDate);
          if (start != null && end != null && end.isAfter(start)) {
            final total = end.difference(start).inDays;
            daysLeft = end.difference(DateTime.now()).inDays.clamp(0, total);
            planUsed = total == 0 ? 0 : (total - daysLeft) / total;
          }
        }

        Future<void> newRequest() async {
          if (await careRequestForm(context)) await reload();
        }

        return DashPage(
          onRefresh: reload,
          children: [
            DashHeader(
              subtitle: 'Professional care for your loved ones',
              kpis: [
                HeaderKpi('Open requests', '${open.length}',
                    Icons.assignment_rounded),
                HeaderKpi('Care done', '$done', Icons.task_alt_rounded),
                HeaderKpi('Patients', '${d.patients.length}',
                    Icons.personal_injury_rounded),
              ],
              action: 'Get care now',
              onAction: newRequest,
            ),
            if (open.isNotEmpty) ...[
              const DashTitle('Where is my request?',
                  link: 'All requests', path: '/care-requests'),
              StepTracker(
                title: open.first.serviceName,
                subtitle: 'For ${open.first.patientName} - '
                    '${Fmt.date(open.first.preferredDate) ?? '-'}',
                steps: _steps,
                current: _stepOf(open.first.status),
                path: '/care-requests',
              ),
            ],
            const DashTitle('My care plan', link: 'Plans', path: '/subscriptions'),
            SimpleCard(
              onTap: () => switchTab(context, '/subscriptions'),
              child: Row(
                children: [
                  SizedBox(
                    width: 58,
                    height: 58,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: activePlan == null ? 0 : 1 - planUsed,
                          strokeWidth: 5,
                          backgroundColor: AppColors.border,
                          color: AppColors.primary,
                        ),
                        Icon(
                            activePlan == null
                                ? Icons.workspace_premium_outlined
                                : Icons.verified_rounded,
                            color: AppColors.primary),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(activePlan?.planName ?? 'No active plan',
                            style: t.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        Text(
                            activePlan == null
                                ? 'Save more with a monthly care plan.'
                                : '${daysLeft ?? '-'} days left - till ${Fmt.date(activePlan.endDate) ?? '-'}',
                            style: t.bodySmall),
                      ],
                    ),
                  ),
                  Text(activePlan == null ? 'View plans' : 'Details',
                      style: t.bodySmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            const DashTitle('My payments', link: 'All', path: '/payments'),
            SplitBarCard(
              title: 'Payments',
              segments: [
                Segment('Paid', _sum(paid), AppColors.success),
                Segment('To pay', _sum(pending), AppColors.warning),
              ],
              action: pending.isEmpty ? null : '${pending.length} to pay - pay now',
              path: '/payments',
            ),
            const DashTitle('At a glance'),
            KpiGrid([
              KpiItem(Icons.medical_services_outlined, 'Instruments',
                  '$activeInstruments',
                  caption: 'Wheelchair, bed, oxygen ...', path: '/equipment'),
              KpiItem(Icons.report_problem_outlined, 'Open complaints',
                  '$openComplaints',
                  color: AppColors.danger, path: '/complaints'),
            ]),
            const DashTitle('Shortcuts'),
            ShortcutGrid([
              Shortcut(Icons.add_box_outlined, 'New request', onTap: newRequest),
              const Shortcut(Icons.personal_injury_outlined, 'Patients',
                  path: '/patients'),
              const Shortcut(Icons.medical_services_outlined, 'Instruments',
                  path: '/equipment'),
              const Shortcut(Icons.receipt_long_outlined, 'Invoices',
                  path: '/invoices'),
              const Shortcut(Icons.star_outline_rounded, 'Rate caretaker',
                  path: '/ratings'),
              const Shortcut(Icons.report_problem_outlined, 'Complaints',
                  path: '/complaints'),
              const Shortcut(Icons.volunteer_activism_outlined, 'Services',
                  path: '/services'),
              const Shortcut(Icons.workspace_premium_outlined, 'Plans',
                  path: '/subscriptions'),
            ]),
            DashTitle('Recent activity',
                link: d.requests.isEmpty ? null : 'See all',
                path: '/care-requests'),
            if (d.requests.isEmpty)
              const SimpleCard(
                child: Text('No requests yet. Tap "Get care now" above to '
                    'send your first request.'),
              ),
            for (final r in latest.take(3))
              ActivityTile(
                icon: r.status == 'COMPLETED'
                    ? Icons.check_rounded
                    : Icons.assignment_outlined,
                title: r.serviceName,
                subtitle:
                    'For ${r.patientName} - ${Fmt.date(r.preferredDate) ?? '-'}',
                trailing: StatusChip(r.status),
                onTap: () => switchTab(context, '/care-requests'),
              ),
          ],
        );
      },
    );
  }
}
