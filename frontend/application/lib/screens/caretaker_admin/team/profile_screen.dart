import 'package:flutter/material.dart' hide Text;

import '../../../l10n/tr_text.dart';
import '../../../config/app_config.dart';
import '../../../models/request/auth_requests.dart';
import '../../../models/team/team_models.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/helpers.dart';
import '../../../widgets/common/async_view.dart';
import '../../../widgets/dialogs/app_form.dart';
import '../../../widgets/dialogs/logout.dart';
import '../../../widgets/simple/simple_design.dart'
    show SimpleCard, SimpleSectionTitle;
import '../../../widgets/text_fields/form_field_spec.dart';
import '../../../utils/input_formatters.dart';
import '../../../utils/validators.dart';
import '../../shared/context_ext.dart';
import '../../shared/documents_section.dart';

/// Caretaker admin's own profile with bank details.
class TeamAdminProfileScreen extends StatelessWidget {
  const TeamAdminProfileScreen({super.key});

  Future<void> _edit(BuildContext context, AdminProfile p,
      Future<void> Function() reload) async {
    final api = context.services.team;
    final ok = await showAppForm(
      context,
      title: 'Edit my profile',
      fields: [
        const FormFieldSpec('profile_photo', 'Profile photo', type: FieldType.image),
        FormFieldSpec('first_name', 'First name', required: true, initial: p.firstName),
        FormFieldSpec('last_name', 'Last name', initial: p.lastName),
        FormFieldSpec('phone', 'Mobile number',
            type: FieldType.phone, required: true, initial: p.phone),
        FormFieldSpec('address', 'Address', type: FieldType.multiline, initial: p.address),
        FormFieldSpec('pincode', 'Pincode',
            type: FieldType.phone,
            initial: p.pincode,
            maxLength: 6,
            formatters: [digitsOnly],
            helper: 'Type the pincode to fill the city',
            validator: (v) => v.isEmpty ? null : Validators.pincode(v),
            autofill: context.lookup.addressFill),
        FormFieldSpec('city', 'City', initial: p.city),
        FormFieldSpec('bank_account_holder', 'Bank: account holder name',
            initial: p.bankAccountHolder),
        FormFieldSpec('bank_name', 'Bank name', initial: p.bankName),
        FormFieldSpec('bank_account_number', 'Bank account number',
            initial: p.bankAccountNumber,
            validator: Validators.accountNumber,
            formatters: [digitsOnly],
            maxLength: 18),
        FormFieldSpec('bank_ifsc', 'IFSC code',
            initial: p.bankIfsc,
            validator: Validators.ifsc,
            formatters: [IfscFormatter()],
            maxLength: 11,
            helper: 'Capital letters are added automatically'),
        FormFieldSpec('upi_id', 'UPI ID (optional)',
            initial: p.upiId,
            validator: Validators.upi,
            formatters: [UpiFormatter()]),
      ],
      onSubmit: (v, photo) => api.updateMyProfile(v, photo),
    );
    if (ok) await reload();
  }

  @override
  Widget build(BuildContext context) {
    final api = context.services.team;
    return AsyncView<AdminProfile>(
      load: api.myProfile,
      builder: (context, p, reload) {
        final t = Theme.of(context).textTheme;
        Widget section(String title, List<(String, String?)> rows) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SimpleSectionTitle(title),
                SimpleCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Column(children: [
                    for (final r in rows)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(width: 130, child: Text(r.$1, style: t.bodySmall)),
                            Expanded(child: Text(Fmt.text(r.$2), style: t.bodyMedium)),
                          ],
                        ),
                      ),
                  ]),
                ),
              ],
            );
        final acc = p.bankAccountNumber ?? '';
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              SimpleCard(
                child: Row(children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: AppColors.tonal,
                    foregroundColor: AppColors.primary,
                    backgroundImage: p.profilePhoto == null
                        ? null
                        : NetworkImage(AppConfig.mediaUrl(p.profilePhoto!)),
                    child: p.profilePhoto == null
                        ? Text(p.name[0].toUpperCase(), style: t.titleLarge)
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name, style: t.titleMedium),
                        Text('${p.designation ?? 'Caretaker Admin'} - ${p.employeeCode}',
                            style: t.bodySmall),
                        Text('Team: ${p.teamSize} caretakers', style: t.bodySmall),
                      ],
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => _edit(context, p, reload),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit profile'),
              ),
              section('Contact', [
                ('Email', p.email),
                ('Mobile', p.phone),
                ('Address', p.address),
                ('City', p.city),
                ('Pincode', p.pincode),
                ('Joining date', Fmt.date(p.joiningDate)),
              ]),
              section('Bank details', [
                ('Account holder', p.bankAccountHolder),
                ('Bank', p.bankName),
                ('Account no.', acc.length > 4 ? '${'*' * (acc.length - 4)}${acc.substring(acc.length - 4)}' : acc),
                ('IFSC', p.bankIfsc),
                ('UPI ID', p.upiId),
              ]),
              const SimpleSectionTitle('Documents'),
              const DocumentsSection(),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => showAppForm(
                  context,
                  title: 'Change password',
                  submitLabel: 'Change',
                  fields: const [
                    FormFieldSpec('old_password', 'Current password',
                        type: FieldType.password, required: true),
                    FormFieldSpec('new_password', 'New password',
                        type: FieldType.password, required: true),
                    FormFieldSpec('confirm_password', 'Confirm new password',
                        type: FieldType.password, required: true),
                  ],
                  onSubmit: (v, _) => context.services.auth
                      .changePassword(ChangePasswordRequest.fromForm(v)),
                ),
                icon: const Icon(Icons.lock_outline),
                label: const Text('Change password'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                onPressed: () => confirmLogout(context),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Log out'),
              ),
            ],
          ),
        );
      },
    );
  }
}
