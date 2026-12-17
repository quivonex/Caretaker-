import 'package:flutter/material.dart';

import '../../../models/care_requests/care_request_model.dart';
import '../../../models/complaints/complaint_model.dart';
import '../../../models/equipment/equipment_request_model.dart';
import '../../../models/payouts/payout_model.dart';
import '../../../models/team/team_models.dart';
import '../../../services/app_services.dart';
import '../../../utils/app_colors.dart';
import '../../../widgets/common/async_view.dart';
import '../../../widgets/simple/advanced_dashboard.dart';
import '../../shared/context_ext.dart';

class _Data {
  const _Data(this.requests, this.team, this.money, this.payouts,
      this.complaints, this.instruments);
  final List<CareRequestModel> requests;
  final List<TeamMember> team;
  final PaymentsOverview? money;
  final PayoutSummary? payouts;
  final List<ComplaintModel> complaints;
  final List<EquipmentRequestModel> instruments;
}

/// Caretaker admin home: team today, what needs attention, requests by
/// stage, money in and out, best caretakers and who is working now.
class TeamHomeScreen extends StatelessWidget {
  const TeamHomeScreen({super.key});

  static Future<_Data> _load(AppServices s) async {
    Future<T> safe<T>(Future<T> f, T fallback) async {
      try {
        return await f;
      } catch (_) {
        return fallback;
      }
    }

    final r = await Future.wait<dynamic>([
      safe(s.careRequests.all(), const <CareRequestModel>[]),
      safe(s.team.team(), const <TeamMember>[]),
      safe<PaymentsOverview?>(s.team.paymentsOverview(), null),
      safe<PayoutSummary?>(s.payouts.all(), null),
      safe(s.complaints.all(), const <ComplaintModel>[]),
      safe(s.equipment.all(), const <EquipmentRequestModel>[]),
    ]);
    return _Data(
      r[0] as List<CareRequestModel>,
      r[1] as List<TeamMember>,
      r[2] as PaymentsOverview?,
      r[3] as PayoutSummary?,
      r[4] as List<ComplaintModel>,
      r[5] as List<EquipmentRequestModel>,
    );
  }

  static double _n(String? v) => double.tryParse(v ?? '') ?? 0;

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    return AsyncView<_Data>(
      load: () => _load(services),
      builder: (context, d, reload) {
        final team = d.team;
        final present = team.where((m) => m.checkedInToday).length;
        final working = team.where((m) => m.activeJobs > 0).length;
        final fresh = d.requests
            .where((x) =>
                !x.acceptedByOther &&
                !x.acceptedByMe &&
                (x.status == 'PENDING' || x.status == 'REVIEWING'))
            .length;
        final running = d.requests
            .where((x) =>
                x.acceptedByMe &&
                !const {'COMPLETED', 'CANCELLED', 'REJECTED'}
                    .contains(x.status))
            .length;
        final waitingAnswer = team.fold<int>(0, (s, m) => s + m.newJobs);
        final openComplaints = d.complaints
            .where((c) =>
                !const {'RESOLVED', 'CLOSED', 'REJECTED'}.contains(c.status))
            .length;
        final newInstruments =
            d.instruments.where((e) => e.status == 'PENDING').length;
        final pipeline = <String, int>{
          'New': d.requests
              .where((x) => x.status == 'PENDING' || x.status == 'REVIEWING')
              .length,
          'Approved': d.requests.where((x) => x.status == 'APPROVED').length,
          'Assigned': d.requests.where((x) => x.status == 'ASSIGNED').length,
          'In care': d.requests.where((x) => x.status == 'IN_PROGRESS').length,
          'Completed': d.requests.where((x) => x.status == 'COMPLETED').length,
        };
        final best = [...team]
          ..sort((a, b) {
            final c = b.completedJobs.compareTo(a.completedJobs);
            return c != 0 ? c : b.avgRating.compareTo(a.avgRating);
          });
        final atWork = team.where((m) => m.currentWork != null).toList();

        return DashPage(
          onRefresh: reload,
          children: [
            DashHeader(
              subtitle: team.isEmpty
                  ? 'Add your first caretaker to get started.'
                  : '$present of ${team.length} caretakers checked in today',
              kpis: [
                HeaderKpi('Team', '${team.length}', Icons.groups_rounded),
                HeaderKpi('Present', '$present', Icons.how_to_reg_rounded),
                HeaderKpi('Working', '$working', Icons.work_history_rounded),
              ],
            ),
            const DashTitle('Needs your attention'),
            KpiGrid([
              KpiItem(Icons.fiber_new_rounded, 'New requests', '$fresh',
                  color: AppColors.info,
                  caption: 'Accept before another admin',
                  path: '/care-requests'),
              KpiItem(Icons.assignment_ind_outlined, 'My running requests',
                  '$running',
                  caption: '$waitingAnswer waiting for caretaker',
                  path: '/care-requests'),
              KpiItem(Icons.report_problem_outlined, 'Open complaints',
                  '$openComplaints',
                  color: AppColors.danger, path: '/complaints'),
              KpiItem(Icons.medical_services_outlined, 'Instrument requests',
                  '$newInstruments',
                  color: AppColors.warning, path: '/equipment'),
            ]),
            const DashTitle('Requests by stage',
                link: 'Open', path: '/care-requests'),
            BarChartCard(data: pipeline, path: '/care-requests'),
            const DashTitle('Money', link: 'Payments', path: '/payments'),
            SplitBarCard(
              title: 'From customers',
              segments: [
                Segment('Collected', _n(d.money?.paidAmount), AppColors.success),
                Segment('Verifying', _n(d.money?.pendingAmount),
                    AppColors.warning),
                Segment('Due', _n(d.money?.dueAmount), AppColors.danger),
              ],
              path: '/payments',
            ),
            const SizedBox(height: 10),
            SplitBarCard(
              title: 'To caretakers',
              segments: [
                Segment('Paid', _n(d.payouts?.paidAmount), AppColors.success),
                Segment('To pay', _n(d.payouts?.pendingAmount),
                    AppColors.warning),
                Segment('Requested', _n(d.payouts?.requestedAmount),
                    AppColors.info),
              ],
              action: (d.payouts?.requestedCount ?? 0) > 0
                  ? '${d.payouts!.requestedCount} payment request(s) - pay now'
                  : 'Pay caretakers',
              path: '/payments',
            ),
            if (best.isNotEmpty) ...[
              const DashTitle('Top caretakers',
                  link: 'Team', path: '/caretakers'),
              RankList([
                for (final m in best.take(5))
                  RankRow(
                    m.name,
                    '${m.completedJobs} jobs done - ${m.presentDays} days present',
                    m.avgRating == 0 ? '-' : '★ ${m.avgRating.toStringAsFixed(1)}',
                    badge: m.checkedInToday ? 'Present' : null,
                  ),
              ], path: '/caretakers'),
            ],
            if (atWork.isNotEmpty) ...[
              const DashTitle('Working right now',
                  link: 'Work status', path: '/assignments'),
              RankList([
                for (final m in atWork.take(5))
                  RankRow(m.name, m.currentPatient ?? '', m.currentWork ?? ''),
              ], path: '/assignments', numbered: false),
            ],
            const DashTitle('Shortcuts'),
            const ShortcutGrid([
              Shortcut(Icons.person_add_alt_1_outlined, 'Add caretaker',
                  path: '/caretakers'),
              Shortcut(Icons.event_available_outlined, 'Attendance',
                  path: '/attendance'),
              Shortcut(Icons.timeline_rounded, 'Work status',
                  path: '/assignments'),
              Shortcut(Icons.insights_outlined, 'Performance',
                  path: '/performance'),
              Shortcut(Icons.star_outline_rounded, 'Ratings', path: '/ratings'),
              Shortcut(Icons.schedule_rounded, 'Availability',
                  path: '/availability'),
              Shortcut(Icons.card_membership_outlined, 'Subscriptions',
                  path: '/subscriptions'),
              Shortcut(Icons.bar_chart_rounded, 'Reports', path: '/reports'),
            ]),
          ],
        );
      },
    );
  }
}
