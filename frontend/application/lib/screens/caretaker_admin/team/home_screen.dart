import 'package:flutter/material.dart';

import '../../../models/care_requests/care_request_model.dart';
import '../../../models/complaints/complaint_model.dart';
import '../../../models/equipment/equipment_request_model.dart';
import '../../../models/payouts/payout_model.dart';
import '../../../models/team/team_models.dart';
import '../../../services/app_services.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/helpers.dart';
import '../../../widgets/cards/dashboard_view.dart';
import '../../../widgets/cards/stat_card.dart';
import '../../../widgets/navigation/nav_item.dart';
import '../../../widgets/simple/simple_design.dart'
    show SimpleCard, SimpleSectionTitle;
import '../../shared/context_ext.dart';

/// Caretaker admin home: new customer requests, team today, money.
class TeamHomeScreen extends StatelessWidget {
  const TeamHomeScreen({super.key});

  Future<DashboardData> _load(AppServices s) async {
    Future<T> safe<T>(Future<T> f, T fallback) async {
      try {
        return await f;
      } catch (_) {
        return fallback;
      }
    }
    final r = await Future.wait<dynamic>([
      s.careRequests.all(),
      safe(s.team.team(), const <TeamMember>[]),
      safe<PaymentsOverview?>(s.team.paymentsOverview(), null),
      safe<PayoutSummary?>(s.payouts.all(), null),
      safe(s.complaints.all(), const <ComplaintModel>[]),
      safe(s.equipment.all(), const <EquipmentRequestModel>[]),
    ]);
    final requests = r[0] as List<CareRequestModel>;
    final team = r[1] as List<TeamMember>;
    final money = r[2] as PaymentsOverview?;
    final payouts = r[3] as PayoutSummary?;
    final complaints = r[4] as List<ComplaintModel>;
    final instruments = r[5] as List<EquipmentRequestModel>;

    final fresh = requests.where((x) => !x.acceptedByOther && !x.acceptedByMe &&
        (x.status == 'PENDING' || x.status == 'REVIEWING')).length;
    final mine = requests.where((x) => x.acceptedByMe &&
        !const {'COMPLETED', 'CANCELLED', 'REJECTED'}.contains(x.status)).length;

    return DashboardData(
      highlight: fresh > 0
          ? Stat('$fresh new customer request(s)', 'Accept before another admin does.',
              Icons.notification_important_outlined, path: '/care-requests')
          : null,
      top: const [_QuickActions()],
      stats: [
        Stat('New requests', '$fresh', Icons.fiber_new_outlined, path: '/care-requests'),
        Stat('My requests', '$mine', Icons.assignment_ind_outlined, path: '/care-requests'),
        Stat('Team', '${team.length}', Icons.groups_outlined, path: '/caretakers'),
        Stat('Present today', '${team.where((m) => m.checkedInToday).length}',
            Icons.event_available_outlined, path: '/attendance'),
        Stat('Working now', '${team.where((m) => m.activeJobs > 0).length}',
            Icons.timeline, path: '/assignments'),
        Stat('Customer paid', Fmt.money(money?.paidAmount) ?? '-',
            Icons.payments_outlined, path: '/payments'),
        Stat('Customer due', Fmt.money(money?.dueAmount) ?? '-',
            Icons.pending_actions_outlined, path: '/payments'),
        Stat('Caretaker payout pending', Fmt.money(payouts?.pendingAmount) ?? '-',
            Icons.account_balance_wallet_outlined, path: '/payments'),
        Stat('Open complaints',
            '${complaints.where((c) => !const {'RESOLVED', 'CLOSED', 'REJECTED'}.contains(c.status)).length}',
            Icons.report_problem_outlined, path: '/complaints'),
        Stat('Instrument requests',
            '${instruments.where((e) => e.status == 'PENDING').length} new',
            Icons.medical_services_outlined, path: '/equipment'),
      ],
      extra: [
        if (team.any((m) => m.currentWork != null)) ...[
          const SimpleSectionTitle('Team at work'),
          for (final m in team.where((m) => m.currentWork != null).take(5))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SimpleCard(
                child: Row(children: [
                  const Icon(Icons.person_outline, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Expanded(child: Text('${m.name} - ${m.currentPatient ?? ''}')),
                  Text(m.currentWork ?? ''),
                ]),
              ),
            ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    return DashboardView(
      chip: 'Caretaker admin',
      title: 'Your team today',
      load: () => _load(services),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    const actions = <(IconData, String, String)>[
      (Icons.assignment_outlined, 'Customer requests', '/care-requests'),
      (Icons.groups_outlined, 'My team', '/caretakers'),
      (Icons.event_available_outlined, 'Attendance', '/attendance'),
      (Icons.payments_outlined, 'Payments', '/payments'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SimpleSectionTitle('Quick actions'),
        LayoutBuilder(builder: (context, c) {
          const gap = 10.0;
          final width = (c.maxWidth - gap) / 2;
          return Wrap(spacing: gap, runSpacing: gap, children: [
            for (final a in actions)
              SizedBox(
                width: width,
                child: SimpleCard(
                  onTap: () => goTo(context, a.$3),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                  child: Row(children: [
                    Icon(a.$1, color: AppColors.primary, size: 22),
                    const SizedBox(width: 10),
                    Expanded(child: Text(a.$2, style: Theme.of(context).textTheme.labelLarge)),
                  ]),
                ),
              ),
          ]);
        }),
      ],
    );
  }
}
