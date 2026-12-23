import 'package:flutter/material.dart' hide Text;

import '../../../l10n/tr_text.dart';
import '../../../config/app_config.dart';
import '../../../models/team/team_models.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/helpers.dart';
import '../../../widgets/common/async_view.dart';
import '../../../widgets/common/status_chip.dart';
import '../../../widgets/simple/motion.dart';
import '../../../widgets/simple/simple_design.dart'
    show SimpleCard, SimpleSectionTitle;
import '../../shared/context_ext.dart';
import '../../shared/documents_section.dart';
import '../../shared/options.dart';
import 'attendance_screen.dart';
import 'register_caretaker_screen.dart';
import 'common.dart';

/// Caretaker admin: the caretakers registered under them.
class TeamScreen extends StatefulWidget {
  const TeamScreen({super.key});

  /// Email -> OTP -> verify -> details. Employee code is automatic.
  static Future<bool> register(BuildContext context) =>
      RegisterCaretakerScreen.open(context);

  @override
  State<TeamScreen> createState() => _TeamScreenState();

  static void _details(BuildContext context, TeamMember m) =>
      _TeamScreenState._details(context, m);
}

/// Filters of the team list.
class _TeamFilter {
  String query = '';
  String? gender;
  String? status; // FREE | WORKING | PRESENT
  String? verification;
  bool? addicted;
  bool? hasCertificate;

  bool get isEmpty =>
      query.trim().isEmpty &&
      gender == null &&
      status == null &&
      verification == null &&
      addicted == null &&
      hasCertificate == null;

  bool matches(TeamMember m) {
    final c = m.profile;
    if (gender != null && c.gender != gender) return false;
    if (verification != null && c.verificationStatus != verification) {
      return false;
    }
    if (addicted != null && c.isAddicted != addicted) return false;
    if (hasCertificate != null &&
        (c.policeCertificate ?? '').isNotEmpty != hasCertificate) {
      return false;
    }
    switch (status) {
      case 'FREE':
        if (m.activeJobs > 0) return false;
      case 'WORKING':
        if (m.activeJobs == 0) return false;
      case 'PRESENT':
        if (!m.checkedInToday) return false;
    }
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return [m.name, c.phone, c.skills, c.employeeCode, c.address, c.languages]
        .any((v) => (v ?? '').toLowerCase().contains(q));
  }
}

class _TeamScreenState extends State<TeamScreen> {
  final _filter = _TeamFilter();

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 6, bottom: 6),
        child: FilterChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => setState(onTap),
          visualDensity: VisualDensity.compact,
        ),
      );

  Widget _filters() {
    final f = _filter;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          decoration: InputDecoration(
            isDense: true,
            prefixIcon: Icon(Icons.search_rounded),
            hintText: tr('Search name, mobile, skill, area'),
          ),
          onChanged: (v) => setState(() => f.query = v),
        ),
        const SizedBox(height: 8),
        Wrap(children: [
          _chip('Free', f.status == 'FREE',
              () => f.status = f.status == 'FREE' ? null : 'FREE'),
          _chip('Working', f.status == 'WORKING',
              () => f.status = f.status == 'WORKING' ? null : 'WORKING'),
          _chip('Present today', f.status == 'PRESENT',
              () => f.status = f.status == 'PRESENT' ? null : 'PRESENT'),
          _chip('Ladies', f.gender == 'FEMALE',
              () => f.gender = f.gender == 'FEMALE' ? null : 'FEMALE'),
          _chip('Gents', f.gender == 'MALE',
              () => f.gender = f.gender == 'MALE' ? null : 'MALE'),
          _chip('Verified', f.verification == 'VERIFIED',
              () => f.verification =
                  f.verification == 'VERIFIED' ? null : 'VERIFIED'),
          _chip('Non addict', f.addicted == false,
              () => f.addicted = f.addicted == false ? null : false),
          _chip('Certificate uploaded', f.hasCertificate == true,
              () => f.hasCertificate = f.hasCertificate == true ? null : true),
        ]),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final api = context.services.team;
    return AsyncView<List<TeamMember>>(
      load: api.team,
      builder: (context, all, reload) {
        final t = Theme.of(context).textTheme;
        final team = all.where(_filter.matches).toList();
        final today = team.where((m) => m.checkedInToday).length;
        final busy = team.where((m) => m.activeJobs > 0).length;
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Row(children: [
                AmountTile('Team', '${team.length}', color: Accents.blue),
                const SizedBox(width: 8),
                AmountTile('Working now', '$busy', color: Accents.violet),
                const SizedBox(width: 8),
                AmountTile('Present today', '$today', color: Accents.green),
              ]),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () async {
                  if (await TeamScreen.register(context)) await reload();
                },
                icon: const Icon(Icons.person_add_alt_1_outlined),
                label: const Text('Add caretaker'),
              ),
              const SimpleSectionTitle('My caretakers'),
              _filters(),
              const SizedBox(height: 8),
              if (all.isEmpty)
                const EmptyNote('No caretakers yet. Register your first caretaker.')
              else if (team.isEmpty)
                const EmptyNote('No caretaker matches these filters.'),
              for (final m in team)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SimpleCard(
                    onTap: () => TeamScreen._details(context, m),
                    child: Row(
                      children: [
                        _Avatar(m),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  [
                                    m.name,
                                    if (m.profile.age != null)
                                      '${m.profile.age} yrs',
                                    if ((m.profile.gender ?? '').isNotEmpty)
                                      genderLabel(m.profile.gender),
                                  ].join(' - '),
                                  style: t.titleSmall),
                              Text(
                                m.currentWork == null
                                    ? '${m.completedJobs} jobs done - ${m.avgRating == 0 ? 'no rating' : '★ ${m.avgRating}'}'
                                    : '${m.currentWork} - ${m.currentPatient ?? ''}',
                                style: t.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        if (m.checkedInToday)
                          const Tag('Present', color: AppColors.success)
                        else if (m.newJobs > 0)
                          Tag('${m.newJobs} new'),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  static void _details(BuildContext context, TeamMember m) {
    final c = m.profile;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheet) {
        final t = Theme.of(sheet).textTheme;
        Widget row(String label, String? value) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 120, child: Text(label, style: t.bodySmall)),
                  Expanded(child: Text(Fmt.text(value), style: t.bodyMedium)),
                ],
              ),
            );
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.8,
          maxChildSize: 0.95,
          builder: (_, controller) => ListView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              Row(children: [
                _Avatar(m),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.name, style: t.titleMedium),
                      Text('${c.employeeCode} - ${c.userEmail}', style: t.bodySmall),
                    ],
                  ),
                ),
                StatusChip(c.verificationStatus),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                AmountTile('Active jobs', '${m.activeJobs}', color: Accents.blue),
                const SizedBox(width: 8),
                AmountTile('Done', '${m.completedJobs}', color: Accents.green),
                const SizedBox(width: 8),
                AmountTile('Days', '${m.presentDays}', color: Accents.violet),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                AmountTile('Payout pending', Fmt.money(m.payoutPending) ?? '-',
                    color: AppColors.warning),
                const SizedBox(width: 8),
                AmountTile('Paid', Fmt.money(m.payoutPaid) ?? '-',
                    color: AppColors.success),
              ]),
              const SimpleSectionTitle('Current work'),
              Text(m.currentWork == null
                  ? 'No job right now.'
                  : '${m.currentWork} - ${m.currentPatient ?? ''}'),
              const SimpleSectionTitle('Profile'),
              row('Mobile', c.phone),
              row('Gender', (c.gender ?? '').isEmpty ? null : Fmt.label(c.gender)),
              row('Date of birth', Fmt.date(c.dateOfBirth)),
              row('Age', c.age == null ? null : '${c.age} years'),
              row('Aadhaar', c.aadhaarNumber),
              row('Addiction', addictionLabel(c.isAddicted)),
              row('Non-criminal cert.', (c.policeCertificate ?? '').isEmpty
                  ? 'Not uploaded'
                  : 'Uploaded${(c.policeCertificateNumber ?? '').isEmpty ? '' : ' - ${c.policeCertificateNumber}'}'),
              row('Address', c.address),
              row('Pincode', c.pincode),
              row('Experience', c.experienceYears == null ? null : '${c.experienceYears} years'),
              row('Qualification', c.qualification),
              row('Skills', c.skills),
              row('Languages', c.languages),
              row('Emergency', [c.emergencyContactName, c.emergencyContactNumber]
                  .whereType<String>().where((x) => x.isNotEmpty).join(' - ')),
              const SimpleSectionTitle('Bank details'),
              row('Account holder', c.bankAccountHolder),
              row('Bank', c.bankName),
              row('Account no.', c.bankAccountNumber),
              row('IFSC', c.bankIfsc),
              row('UPI ID', c.upiId),
              const SimpleSectionTitle('Documents'),
              DocumentsSection(userId: c.user),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(sheet);
                  Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      appBar: AppBar(title: Text('Attendance - ${m.name}')),
                      body: TeamAttendanceScreen(caretakerUserId: c.user),
                    ),
                  ));
                },
                icon: const Icon(Icons.event_available_outlined),
                label: const Text('See attendance'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar(this.m);
  final TeamMember m;

  @override
  Widget build(BuildContext context) {
    final photo = m.profile.profilePhoto;
    final color = Accents.forText(m.name);
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color.withValues(alpha: .35), width: 1.5),
      ),
      child: CircleAvatar(
        radius: 24,
        backgroundColor: Accents.soft(color),
        foregroundColor: color,
        // Photo on top; the initial stays if the photo cannot load.
        foregroundImage: photo == null || photo.isEmpty
            ? null
            : NetworkImage(AppConfig.mediaUrl(photo)),
        onForegroundImageError:
            photo == null || photo.isEmpty ? null : (_, __) {},
        child: Text(m.name.isEmpty ? '?' : m.name[0].toUpperCase(),
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
      ),
    );
  }
}
