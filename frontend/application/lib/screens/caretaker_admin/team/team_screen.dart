import 'package:flutter/material.dart';

import '../../../api/api_exception.dart';
import '../../../config/app_config.dart';
import '../../../models/team/team_models.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/helpers.dart';
import '../../../widgets/common/async_view.dart';
import '../../../widgets/common/status_chip.dart';
import '../../../widgets/dialogs/app_form.dart';
import '../../../widgets/dialogs/dialogs.dart';
import '../../../widgets/simple/simple_design.dart'
    show SimpleCard, SimpleSectionTitle;
import '../../../widgets/text_fields/form_field_spec.dart';
import '../../shared/context_ext.dart';
import 'attendance_screen.dart';
import 'common.dart';

/// Caretaker admin: the caretakers registered under them.
class TeamScreen extends StatelessWidget {
  const TeamScreen({super.key});

  /// Step 1: OTP to the caretaker's e-mail. Step 2: details + OTP.
  static Future<bool> register(BuildContext context) async {
    final api = context.services;
    String? email;
    final sent = await showAppForm(
      context,
      title: 'Register caretaker (1/2)',
      submitLabel: 'Send OTP',
      fields: const [
        FormFieldSpec('email', 'Caretaker email',
            type: FieldType.email,
            required: true,
            helper: 'An OTP is sent to this email. Ask the caretaker for it.'),
      ],
      onSubmit: (v, _) async {
        email = '${v['email']}'.trim().toLowerCase();
        return api.team.sendRegistrationOtp(email!);
      },
    );
    if (!sent || email == null || !context.mounted) return false;
    return showAppForm(
      context,
      title: 'Register caretaker (2/2)',
      submitLabel: 'Create account',
      fields: [
        const FormFieldSpec('otp', 'OTP from caretaker email',
            type: FieldType.integer, required: true),
        const FormFieldSpec('first_name', 'First name', required: true),
        const FormFieldSpec('last_name', 'Last name'),
        const FormFieldSpec('phone', 'Mobile number',
            type: FieldType.phone, required: true),
        const FormFieldSpec('password', 'Login password',
            type: FieldType.password,
            required: true,
            helper: 'Give this to the caretaker. They can also log in with OTP.'),
        const FormFieldSpec('employee_code', 'Employee code', required: true),
        const FormFieldSpec('experience_years', 'Experience (years)',
            type: FieldType.integer),
        const FormFieldSpec('address', 'Address', type: FieldType.multiline),
      ],
      onSubmit: (v, _) async {
        final otp = '${v['otp'] ?? ''}'.trim();
        if (otp.length != 6) {
          throw const ApiException('Enter the 6 digit OTP.');
        }
        return api.team.registerCaretaker(<String, dynamic>{
          ...v,
          'email': email,
          'otp': otp,
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final api = context.services.team;
    return AsyncView<List<TeamMember>>(
      load: api.team,
      builder: (context, team, reload) {
        final t = Theme.of(context).textTheme;
        final today = team.where((m) => m.checkedInToday).length;
        final busy = team.where((m) => m.activeJobs > 0).length;
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Row(children: [
                AmountTile('Team', '${team.length}'),
                const SizedBox(width: 8),
                AmountTile('Working now', '$busy'),
                const SizedBox(width: 8),
                AmountTile('Present today', '$today'),
              ]),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () async {
                  if (await register(context)) await reload();
                },
                icon: const Icon(Icons.person_add_alt_1_outlined),
                label: const Text('Register caretaker (email OTP)'),
              ),
              const SimpleSectionTitle('My caretakers'),
              if (team.isEmpty)
                const EmptyNote('No caretakers yet. Register your first caretaker.'),
              for (final m in team)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SimpleCard(
                    onTap: () => _details(context, m),
                    child: Row(
                      children: [
                        _Avatar(m),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(m.name, style: t.titleSmall),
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
                AmountTile('Active jobs', '${m.activeJobs}'),
                const SizedBox(width: 8),
                AmountTile('Done', '${m.completedJobs}'),
                const SizedBox(width: 8),
                AmountTile('Days', '${m.presentDays}'),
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
    return CircleAvatar(
      radius: 22,
      backgroundColor: AppColors.tonal,
      foregroundColor: AppColors.primary,
      backgroundImage: photo == null ? null : NetworkImage(AppConfig.mediaUrl(photo)),
      child: photo == null ? Text(m.name.isEmpty ? '?' : m.name[0].toUpperCase()) : null,
    );
  }
}
