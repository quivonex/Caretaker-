import 'package:flutter/material.dart';

import '../../../models/care_requests/care_request_model.dart';
import '../../../models/complaints/complaint_model.dart';
import '../../../models/equipment/equipment_request_model.dart';
import '../../../models/payouts/payout_model.dart';
import '../../../models/team/team_models.dart';
import '../../../services/app_services.dart';
import '../../../utils/app_colors.dart';
import '../../../widgets/common/async_view.dart';
import '../../../utils/helpers.dart';
import '../../../widgets/simple/advanced_dashboard.dart'
    show Shortcut, ShortcutGrid;
import '../../../widgets/simple/showcase_dashboard.dart';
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

/// Caretaker admin home in the showcase style: KPI cards with trends, the
/// care requests trend, caretaker availability, recent requests, recent
/// activity and shortcuts.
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

  static int _inWindow(Iterable<String> dates, int fromDaysAgo, int toDaysAgo) {
    final now = DateTime.now();
    final from = now.subtract(Duration(days: fromDaysAgo));
    final to = now.subtract(Duration(days: toDaysAgo));
    return dates.where((raw) {
      final d = DateTime.tryParse(raw)?.toLocal();
      return d != null && d.isAfter(from) && !d.isAfter(to);
    }).length;
  }

  static String? _assignedTo(CareRequestModel r) {
    final list = r.caretakers;
    if (list.isEmpty) return null;
    final accepted = list.where((c) =>
        const {'ACCEPTED', 'COMPLETED'}.contains('${c['status']}'.toUpperCase()));
    final pick = accepted.isNotEmpty ? accepted.first : list.first;
    final name = '${pick['caretaker_name'] ?? ''}'.trim();
    return name.isEmpty ? null : name;
  }

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    return AsyncView<_Data>(
      load: () => _load(services),
      builder: (context, d, reload) {
        final team = d.team;
        final onDuty = team
            .where((m) => m.currentWork != null || (m.checkedInToday && m.activeJobs > 0))
            .length;
        final available = team
            .where((m) =>
                m.checkedInToday && m.currentWork == null && m.activeJobs == 0)
            .length;
        final off = team.length - onDuty - available;

        final dates = d.requests.map((r) => r.createdAt).toList();
        final last30 = _inWindow(dates, 30, 0);
        final prev30 = _inWindow(dates, 60, 30);
        const working = {'ASSIGNED', 'IN_PROGRESS'};
        final assigned = d.requests.where((r) => working.contains(r.status));
        final assignedNow = _inWindow(assigned.map((r) => r.createdAt), 30, 0);
        final assignedBefore = _inWindow(assigned.map((r) => r.createdAt), 60, 30);
        final revenue = _n(d.money?.paidAmount);
        final toPay = _n(d.payouts?.pendingAmount);

        final latest = [...d.requests]
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

        final activity = <ActivityItem>[
          for (final r in latest.take(6))
            ActivityItem(
              Icons.add_rounded,
              AppColors.info,
              'New care request',
              'for ${r.patientName} - ${r.serviceName}',
              r.createdAt,
            ),
          for (final p in d.payouts?.items ?? const [])
            if (p.status == 'PAID' && (p.paidAt ?? '').isNotEmpty)
              ActivityItem(
                Icons.currency_rupee_rounded,
                AppColors.success,
                'Payment sent ${rupees(_n(p.amount))}',
                'to ${p.caretakerName ?? p.caretakerEmail}',
                p.paidAt!,
              )
            else if ((p.requestedAt ?? '').isNotEmpty && p.status != 'PAID')
              ActivityItem(
                Icons.request_quote_outlined,
                AppColors.warning,
                'Payment request ${rupees(_n(p.amount))}',
                'from ${p.caretakerName ?? p.caretakerEmail}',
                p.requestedAt!,
              ),
          for (final c in d.complaints.take(6))
            ActivityItem(Icons.report_problem_outlined, AppColors.danger,
                'Complaint raised', c.subject, c.createdAt),
          for (final e in d.instruments.take(6))
            ActivityItem(Icons.medical_services_outlined, AppColors.primary,
                'Instrument request', e.equipmentName, e.createdAt),
        ]..sort((a, b) => b.when.compareTo(a.when));

        return ShowPage(
          onRefresh: reload,
          header: ShowHeroHeader(
            subtitle: 'Caretaker Admin',
            stats: [
              HeroStat(Icons.groups_rounded, 'Team', '${team.length}',
                  path: '/caretakers'),
              HeroStat(Icons.how_to_reg_rounded, 'Present',
                  '${team.where((m) => m.checkedInToday).length}',
                  color: AppColors.success, path: '/attendance'),
              HeroStat(Icons.work_history_rounded, 'On duty', '$onDuty',
                  color: AppColors.info, path: '/assignments'),
              HeroStat(Icons.currency_rupee_rounded, 'To pay', rupees(toPay),
                  color: AppColors.warning, path: '/payments'),
            ],
          ),
          children: [
            const SizedBox(height: 14),
            TrendKpiGrid([
              TrendKpi(Icons.assignment_rounded, 'Total Requests',
                  '${d.requests.length}',
                  color: AppColors.primary,
                  change: changeOf(last30, prev30),
                  path: '/care-requests'),
              TrendKpi(Icons.groups_rounded, 'Active Caretakers',
                  '${team.length}',
                  color: AppColors.info, path: '/caretakers'),
              TrendKpi(Icons.check_rounded, 'Assigned Jobs',
                  '${assigned.length}',
                  color: AppColors.success,
                  change: changeOf(assignedNow, assignedBefore),
                  path: '/assignments'),
              TrendKpi(Icons.currency_rupee_rounded, 'Revenue',
                  rupees(revenue),
                  color: AppColors.orangeAccent, path: '/payments'),
            ]),
            const SizedBox(height: 16),
            LineTrendCard(title: 'Care Requests Trend', dates: dates),
            const ShowTitle('Caretaker Availability',
                link: 'Attendance', path: '/attendance'),
            DonutCard(
              title: 'Caretakers today',
              path: '/attendance',
              parts: [
                DonutPart('Available', available, AppColors.primary),
                DonutPart('On Duty', onDuty, const Color(0xFF899ED9)),
                DonutPart('Not checked in', off, AppColors.orangeAccent),
              ],
            ),
            const ShowTitle('Recent Care Requests', path: '/care-requests'),
            RecentRequestsCard(
              path: '/care-requests',
              rows: [
                for (final r in latest.take(5))
                  RecentRow(
                    patient: r.patientName,
                    service: r.serviceName,
                    status: r.status,
                    assignedTo: _assignedTo(r),
                    date: Fmt.date(r.preferredDate),
                  ),
              ],
            ),
            const ShowTitle('Recent Activity', link: null),
            ActivityTimeline(activity.take(5).toList()),
            const ShowTitle('Quick Actions', link: null),
            const ShortcutGrid([
              Shortcut(Icons.person_add_alt_1_outlined, 'Add caretaker',
                  path: '/caretakers'),
              Shortcut(Icons.event_available_outlined, 'Attendance',
                  path: '/attendance'),
              Shortcut(Icons.timeline_rounded, 'Work status',
                  path: '/assignments'),
              Shortcut(Icons.account_balance_wallet_outlined, 'Pay caretakers',
                  path: '/payments'),
              Shortcut(Icons.insights_outlined, 'Performance',
                  path: '/performance'),
              Shortcut(Icons.star_outline_rounded, 'Ratings', path: '/ratings'),
              Shortcut(Icons.report_problem_outlined, 'Complaints',
                  path: '/complaints'),
              Shortcut(Icons.medical_services_outlined, 'Instruments',
                  path: '/equipment'),
            ]),
          ],
        );
      },
    );
  }
}
