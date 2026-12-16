import 'package:flutter/material.dart';

import '../../models/care_requests/care_request_model.dart';
import '../../models/complaints/complaint_model.dart';
import '../../models/equipment/equipment_request_model.dart';
import '../../models/invoices/invoice_model.dart';
import '../../models/patients/patient_model.dart';
import '../../models/payments/payment_model.dart';
import '../../models/subscriptions/subscription_models.dart';
import '../../services/app_services.dart';
import '../../utils/helpers.dart';
import '../../widgets/cards/dashboard_view.dart';
import '../../widgets/cards/stat_card.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/navigation/nav_item.dart';
import '../../widgets/simple/dashboard_blocks.dart';
import '../../widgets/simple/simple_design.dart'
    show
        ActivityTile,
        HeroBanner,
        QuickAction,
        QuickActionGrid,
        SeeAllTitle,
        SimpleCard,
        SimpleSectionTitle;
import '../shared/care_request_resources.dart';
import '../shared/context_ext.dart';

/// Customer home, built around the care journey: a banner to ask for
/// care, the key numbers, where the latest request is, the care plan,
/// what to do next and the rest of the account at a glance.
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

  Future<DashboardData> _load(AppServices s) async {
    Future<T> safe<T>(Future<T> f, T fallback) async {
      try {
        return await f;
      } catch (_) {
        return fallback;
      }
    }

    final results = await Future.wait<dynamic>([
      s.careRequests.mine(),
      safe(s.equipment.mine(), const <EquipmentRequestModel>[]),
      safe(s.subscriptions.mine(), const <SubscriptionModel>[]),
      safe(s.payments.mine(), const <PaymentModel>[]),
      safe(s.invoices.mine(), const <InvoiceModel>[]),
      safe(s.complaints.mine(), const <ComplaintModel>[]),
      safe(s.patients.patients(), const <PatientModel>[]),
    ]);
    final requests = results[0] as List<CareRequestModel>;
    final instruments = results[1] as List<EquipmentRequestModel>;
    final plans = results[2] as List<SubscriptionModel>;
    final payments = results[3] as List<PaymentModel>;
    final invoices = results[4] as List<InvoiceModel>;
    final complaints = results[5] as List<ComplaintModel>;
    final patients = results[6] as List<PatientModel>;

    final open = requests.where((r) => !_closed.contains(r.status)).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final paidInstruments = {
      for (final p in payments)
        if (p.equipmentRequestId != null &&
            (p.status == 'PENDING' || p.status == 'SUCCESS'))
          p.equipmentRequestId,
    };
    final toPay = payments.where((p) => p.status == 'PENDING').length +
        instruments
            .where((e) => e.canPay && !paidInstruments.contains(e.id))
            .length;
    final openComplaints = complaints
        .where((c) => !const {'RESOLVED', 'CLOSED', 'REJECTED'}.contains(c.status))
        .length;
    final activePlan = plans.where((p) => p.status == 'ACTIVE').firstOrNull;
    final latest = [...requests]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    // Days used of the active plan.
    double planProgress = 0;
    String? planCaption;
    if (activePlan != null) {
      final start = DateTime.tryParse(activePlan.startDate ?? '');
      final end = DateTime.tryParse(activePlan.endDate);
      if (start != null && end != null && end.isAfter(start)) {
        final total = end.difference(start).inDays;
        final left = end.difference(DateTime.now()).inDays.clamp(0, total);
        planProgress = (total - left) / total;
        planCaption = '$left day${left == 1 ? '' : 's'} left - '
            'valid until ${Fmt.date(activePlan.endDate) ?? '-'}';
      }
    }

    return DashboardData(
      stats: const [],
      layout: [
        Builder(
          builder: (context) => HeroBanner(
            'Professional Care\nFor Your Loved Ones',
            action: 'Get Care Now',
            onAction: () => careRequestForm(context),
          ),
        ),
        const SimpleSectionTitle('My care at a glance'),
        StatStrip([
          Stat('Open requests', '${open.length}', Icons.assignment_outlined,
              path: '/care-requests'),
          Stat('To pay', '$toPay', Icons.payments_outlined, path: '/payments'),
          Stat('Complaints', '$openComplaints',
              Icons.report_problem_outlined,
              path: '/complaints'),
        ]),
        if (open.isNotEmpty) ...[
          const SimpleSectionTitle('Where is my request?'),
          StepTracker(
            title: open.first.serviceName,
            subtitle: 'For ${open.first.patientName} - '
                '${Fmt.date(open.first.preferredDate) ?? '-'}',
            steps: _steps,
            current: _stepOf(open.first.status),
            path: '/care-requests',
          ),
        ],
        const SimpleSectionTitle('My care plan'),
        ProgressCard(
          icon: Icons.workspace_premium_outlined,
          title: activePlan == null ? 'No active plan' : 'Active plan',
          value: activePlan?.planName ?? 'Save more with a monthly plan',
          progress: planProgress,
          caption: planCaption ?? 'Choose a plan that suits your family.',
          action: activePlan == null ? 'View plans' : null,
          path: '/subscriptions',
        ),
        const _QuickActions(),
        const SimpleSectionTitle('My account'),
        MiniTiles([
          Stat('Patients', '${patients.length}', Icons.personal_injury_outlined,
              path: '/patients'),
          Stat(
              'Instruments',
              '${instruments.where((e) => !const {'RETURNED', 'CANCELLED', 'REJECTED'}.contains(e.status)).length}',
              Icons.medical_services_outlined,
              path: '/equipment'),
          Stat('Invoices', '${invoices.length}', Icons.receipt_long_outlined,
              path: '/invoices'),
        ]),
        Builder(
          builder: (context) => SeeAllTitle('Recent Activity',
              onSeeAll: requests.isEmpty
                  ? null
                  : () => goTo(context, '/care-requests')),
        ),
        if (requests.isEmpty)
          const SimpleCard(
            child: Text('No requests yet. Tap "Get Care Now" above to '
                'send your first request.'),
          ),
        for (final r in latest.take(3))
          Builder(
            builder: (context) => ActivityTile(
              icon: r.status == 'COMPLETED'
                  ? Icons.check_rounded
                  : Icons.assignment_outlined,
              title: r.serviceName,
              subtitle: 'For ${r.patientName} - '
                  '${Fmt.date(r.preferredDate) ?? '-'}',
              trailing: StatusChip(r.status),
              onTap: () => goTo(context, '/care-requests'),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    return DashboardView(
      chip: 'Customer',
      title: 'How can we help you today?',
      load: () => _load(services),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    return QuickActionGrid([
      QuickAction(Icons.add_box_outlined, 'New Request',
          () => careRequestForm(context),
          hint: 'Ask for a caretaker for your loved one'),
      QuickAction(Icons.assignment_outlined, 'My Requests',
          () => goTo(context, '/care-requests'),
          hint: 'See the status of your requests'),
      QuickAction(Icons.payments_outlined, 'Payments',
          () => goTo(context, '/payments'),
          hint: 'Pay bills and download invoices'),
      QuickAction(Icons.medical_services_outlined, 'Instruments',
          () => goTo(context, '/equipment'),
          hint: 'Rent medical equipment'),
      QuickAction(Icons.workspace_premium_outlined, 'Plans',
          () => goTo(context, '/subscriptions'),
          hint: 'Choose a care plan'),
    ]);
  }
}
