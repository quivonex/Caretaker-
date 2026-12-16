import 'package:flutter/material.dart';

import '../../../models/care_requests/care_request_model.dart';
import '../../../models/complaints/complaint_model.dart';
import '../../../models/equipment/equipment_request_model.dart';
import '../../../models/payouts/payout_model.dart';
import '../../../models/team/team_models.dart';
import '../../../services/app_services.dart';
import '../../../utils/app_colors.dart';
import '../../../widgets/cards/dashboard_view.dart';
import '../../../widgets/cards/stat_card.dart';
import '../../../widgets/navigation/nav_item.dart';
import '../../../widgets/simple/simple_design.dart'
    show QuickAction, QuickActionGrid, SimpleCard, SimpleSectionTitle;
import '../../../widgets/simple/dashboard_blocks.dart';
import '../../shared/context_ext.dart';

/// Caretaker admin home, built around running the team: who is working
/// today, what needs attention, requests by stage, money and actions.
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

    final present = team.where((m) => m.checkedInToday).length;
    final working = team.where((m) => m.activeJobs > 0).length;
    final openComplaints = complaints
        .where((c) => !const {'RESOLVED', 'CLOSED', 'REJECTED'}.contains(c.status))
        .length;
    final newInstruments =
        instruments.where((e) => e.status == 'PENDING').length;
    final atWork = team.where((m) => m.currentWork != null).take(5).toList();
    final pipeline = <String, int>{
      'New': requests.where((x) => x.status == 'PENDING' || x.status == 'REVIEWING').length,
      'Approved': requests.where((x) => x.status == 'APPROVED').length,
      'Assigned': requests.where((x) => x.status == 'ASSIGNED').length,
      'In care': requests.where((x) => x.status == 'IN_PROGRESS').length,
      'Done': requests.where((x) => x.status == 'COMPLETED').length,
    };

    return DashboardData(
      stats: const [],
      layout: [
        ProgressCard(
          icon: Icons.groups_rounded,
          title: 'Team today',
          value: team.isEmpty
              ? 'No caretakers in your team yet'
              : '$present of ${team.length} caretakers checked in',
          progress: team.isEmpty ? 0 : present / team.length,
          caption: '$working working on a job right now',
          action: 'Attendance',
          path: '/attendance',
        ),
        AttentionList('Needs your attention', [
          AttentionItem(Icons.assignment_outlined, 'New customer requests',
              fresh, '/care-requests',
              hint: 'Accept before another admin does'),
          AttentionItem(Icons.report_problem_outlined, 'Open complaints',
              openComplaints, '/complaints'),
          AttentionItem(Icons.medical_services_outlined, 'Instrument requests',
              newInstruments, '/equipment'),
          AttentionItem(Icons.assignment_ind_outlined, 'My running requests',
              mine, '/care-requests'),
        ]),
        const SimpleSectionTitle('Requests by stage'),
        StatStrip([
          for (final e in pipeline.entries)
            Stat(e.key, '${e.value}', switch (e.key) {
              'New' => Icons.fiber_new_outlined,
              'Approved' => Icons.thumb_up_alt_outlined,
              'Assigned' => Icons.badge_outlined,
              'In care' => Icons.favorite_border_rounded,
              _ => Icons.task_alt_outlined,
            }, path: '/care-requests'),
        ]),
        const SimpleSectionTitle('Money'),
        MoneyCard(
          title: 'Customer payments',
          leftLabel: 'Collected',
          left: money?.paidAmount,
          rightLabel: 'Due',
          right: money?.dueAmount,
          path: '/payments',
        ),
        const SizedBox(height: 10),
        MoneyCard(
          title: 'Caretaker payouts',
          leftLabel: 'Paid',
          left: payouts?.paidAmount,
          rightLabel: 'Pending',
          right: payouts?.pendingAmount,
          path: '/payouts',
        ),
        const _QuickActions(),
        if (atWork.isNotEmpty) ...[
          const SimpleSectionTitle('Team at work'),
          SimpleCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < atWork.length; i++) ...[
                  if (i > 0) const Divider(height: 1, indent: 64),
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.tonal,
                      foregroundColor: AppColors.primary,
                      child: Text(atWork[i].name.isEmpty
                          ? '?'
                          : atWork[i].name[0].toUpperCase()),
                    ),
                    title: Text(atWork[i].name),
                    subtitle: Text(atWork[i].currentPatient ?? ''),
                    trailing: Text(atWork[i].currentWork ?? '',
                        style: const TextStyle(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ],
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
    void open(String path) => goTo(context, path);
    return QuickActionGrid([
      QuickAction(Icons.assignment_outlined, 'Requests',
          () => open('/care-requests'),
          hint: 'New customer requests to accept'),
      QuickAction(Icons.groups_outlined, 'My Team', () => open('/caretakers'),
          hint: 'Your caretakers and their status'),
      QuickAction(Icons.event_available_outlined, 'Attendance',
          () => open('/attendance'),
          hint: "Who is working today"),
      QuickAction(Icons.timeline_rounded, 'Work Status',
          () => open('/assignments'),
          hint: 'Progress of every job'),
      QuickAction(Icons.payments_outlined, 'Payments',
          () => open('/payments'),
          hint: 'Customer payments and payouts'),
    ]);
  }
}
