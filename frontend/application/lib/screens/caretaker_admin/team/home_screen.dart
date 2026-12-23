import 'package:flutter/material.dart';

import '../../../l10n/app_language.dart';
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
import '../../../widgets/simple/motion.dart';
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
        const working = {'ASSIGNED', 'IN_PROGRESS'};
        final assigned = d.requests.where((r) => working.contains(r.status));
        final toPay = _n(d.payouts?.pendingAmount);

        final latest = [...d.requests]
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

        final activity = <ActivityItem>[
          for (final r in latest.take(6))
            ActivityItem(
              Icons.add_rounded,
              AppColors.info,
              'New care request',
              '${trArgs('for {0}', [r.patientName])} - ${r.serviceName}',
              r.createdAt,
            ),
          for (final p in d.payouts?.items ?? const [])
            if (p.status == 'PAID' && (p.paidAt ?? '').isNotEmpty)
              ActivityItem(
                Icons.currency_rupee_rounded,
                AppColors.success,
                'Payment sent ${rupees(_n(p.amount))}',
                trArgs('to {0}', [p.caretakerName ?? p.caretakerEmail]),
                p.paidAt!,
              )
            else if ((p.requestedAt ?? '').isNotEmpty && p.status != 'PAID')
              ActivityItem(
                Icons.request_quote_outlined,
                AppColors.warning,
                'Payment request ${rupees(_n(p.amount))}',
                trArgs('from {0}', [p.caretakerName ?? p.caretakerEmail]),
                p.requestedAt!,
              ),
          for (final c in d.complaints.take(6))
            ActivityItem(Icons.report_problem_outlined, AppColors.danger,
                'Complaint raised', c.subject, c.createdAt),
          for (final e in d.instruments.take(6))
            ActivityItem(Icons.medical_services_outlined, AppColors.primary,
                'Instrument request', e.equipmentName, e.createdAt),
        ]..sort((a, b) => b.when.compareTo(a.when));

        final fresh = d.requests
            .where((x) =>
                !x.acceptedByOther &&
                !x.acceptedByMe &&
                (x.status == 'PENDING' || x.status == 'REVIEWING'))
            .length;
        final toAssign = d.requests
            .where((x) =>
                x.acceptedByMe &&
                x.caretakers.isEmpty &&
                !const {'COMPLETED', 'CANCELLED', 'REJECTED'}
                    .contains(x.status))
            .length;
        final openComplaints = d.complaints
            .where((c) =>
                !const {'RESOLVED', 'CLOSED', 'REJECTED'}.contains(c.status))
            .length;
        final newInstruments =
            d.instruments.where((e) => e.status == 'PENDING').length;

        return ShowPage(
          onRefresh: reload,
          header: const ShowHeroHeader(subtitle: '', badge: 'Team Admin'),
          children: [
            const SizedBox(height: 14),
            SimpleKpiGrid([
              SimpleKpi('New Requests', '$fresh',
                  path: '/care-requests',
                  icon: Icons.assignment_late_outlined,
                  color: Accents.blue),
              SimpleKpi('Active Jobs', '${assigned.length}',
                  path: '/assignments',
                  icon: Icons.work_history_outlined,
                  color: Accents.teal),
              SimpleKpi('Team Present',
                  '${team.where((m) => m.checkedInToday).length}',
                  path: '/attendance',
                  icon: Icons.how_to_reg_outlined,
                  color: Accents.green),
              SimpleKpi('Pending Pay', rupees(toPay),
                  path: '/payments',
                  icon: Icons.account_balance_wallet_outlined,
                  color: Accents.orange),
            ]),
            const SizedBox(height: 12),
            ActionListCard(
              title: 'Needs Your Action',
              rows: [
                ActionRow(Icons.person_add_alt_1_rounded, AppColors.danger,
                    'Assign caretaker',
                    count: toAssign, path: '/care-requests'),
                ActionRow(Icons.warning_rounded, AppColors.danger,
                    'Open complaints',
                    count: openComplaints, path: '/complaints'),
                ActionRow(Icons.schedule_rounded, AppColors.warning,
                    'Pending payouts',
                    count: d.payouts?.requestedCount ?? 0, path: '/payments'),
                ActionRow(Icons.medical_services_rounded, AppColors.info,
                    'Instrument requests',
                    count: newInstruments, path: '/equipment'),
              ],
            ),
            const SizedBox(height: 16),
            LineTrendCard(title: 'Care Requests Trend', dates: dates),
            const ShowTitle('Caretaker Availability',
                link: 'Attendance', path: '/attendance'),
            DonutCard(
              title: 'Caretakers today',
              path: '/attendance',
              parts: [
                DonutPart('Available', available, AppColors.primary),
                DonutPart('On Duty', onDuty, const Color(0xFF8DD5CD)),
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
