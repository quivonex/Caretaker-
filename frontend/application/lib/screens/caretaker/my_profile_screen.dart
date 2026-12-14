import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../config/app_config.dart';
import '../../models/caretakers/caretaker_model.dart';
import '../../models/request/auth_requests.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../utils/validators.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/logout.dart';
import '../../widgets/simple/simple_design.dart'
    show SimpleCard, SimpleSectionTitle;
import '../../widgets/text_fields/form_field_spec.dart';
import '../shared/context_ext.dart';
import '../shared/options.dart';

/// Caretaker's own profile: personal details, address, work experience
/// and bank details. The account itself is created by the caretaker admin.
class CaretakerMyProfileScreen extends StatelessWidget {
  const CaretakerMyProfileScreen({super.key});

  static String? _masked(String? account) {
    if (account == null || account.isEmpty) return null;
    if (account.length <= 4) return account;
    return '${'*' * (account.length - 4)}${account.substring(account.length - 4)}';
  }

  Future<void> _edit(BuildContext context, CaretakerModel c,
      Future<void> Function() reload) async {
    final api = context.services.caretakers;
    final lookup = context.lookup;
    final ok = await showAppForm(
      context,
      title: 'Edit my profile',
      fields: [
        const FormFieldSpec('profile_photo', 'Profile photo',
            type: FieldType.image),
        FormFieldSpec('first_name', 'First name',
            required: true, initial: c.firstName),
        FormFieldSpec('last_name', 'Last name', initial: c.lastName),
        FormFieldSpec('phone', 'Mobile number',
            type: FieldType.phone, required: true, initial: c.phone),
        FormFieldSpec('date_of_birth', 'Date of birth',
            type: FieldType.date, initial: c.dateOfBirth),
        FormFieldSpec('gender', 'Gender',
            type: FieldType.dropdown,
            initial: (c.gender ?? '').isEmpty ? null : c.gender,
            options: choiceOptions(Choices.gender)),
        FormFieldSpec('address', 'Address',
            type: FieldType.multiline, required: true, initial: c.address),
        ...lookup.locationFields(
            state: c.state,
            district: c.district,
            taluka: c.taluka,
            village: c.village),
        FormFieldSpec('pincode', 'Pincode',
            initial: c.pincode, validator: Validators.pincode),
        FormFieldSpec('qualification', 'Qualification',
            initial: c.qualification),
        FormFieldSpec('experience_years', 'Experience (years)',
            type: FieldType.integer, initial: c.experienceYears),
        FormFieldSpec('skills', 'Skills',
            type: FieldType.multiline,
            initial: c.skills,
            helper: 'e.g. elderly care, injections, physiotherapy'),
        FormFieldSpec('languages', 'Languages', initial: c.languages),
        FormFieldSpec('emergency_contact_name', 'Emergency contact name',
            initial: c.emergencyContactName),
        FormFieldSpec('emergency_contact_number', 'Emergency contact number',
            type: FieldType.phone, initial: c.emergencyContactNumber),
        FormFieldSpec('bank_account_holder', 'Bank: account holder name',
            initial: c.bankAccountHolder),
        FormFieldSpec('bank_name', 'Bank name', initial: c.bankName),
        FormFieldSpec('bank_account_number', 'Bank account number',
            initial: c.bankAccountNumber),
        FormFieldSpec('bank_ifsc', 'IFSC code',
            initial: c.bankIfsc, helper: 'e.g. SBIN0001234'),
        FormFieldSpec('upi_id', 'UPI ID (optional)', initial: c.upiId),
      ],
      onSubmit: (values, photo) =>
          api.updateMyProfileValues(values, photo),
    );
    if (ok) await reload();
  }

  Future<void> _password(BuildContext context) async {
    final auth = context.services.auth;
    await showAppForm(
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
      onSubmit: (values, _) =>
          auth.changePassword(ChangePasswordRequest.fromForm(values)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final api = context.services.caretakers;
    return AsyncView<CaretakerModel?>(
      load: () async {
        try {
          return await api.myProfile();
        } on ApiException catch (e) {
          if (e.isNotFound) return null;
          rethrow;
        }
      },
      builder: (context, c, reload) {
        final t = Theme.of(context).textTheme;
        if (c == null) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const SimpleCard(
                child: Text('Your caretaker profile has not been created yet. '
                    'Please contact your caretaker admin.'),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => confirmLogout(context),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Log out'),
              ),
            ],
          );
        }
        final name = [c.firstName, c.lastName]
            .whereType<String>()
            .where((x) => x.isNotEmpty)
            .join(' ');
        Widget section(String title, List<(String, String?)> rows) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SimpleSectionTitle(title),
                SimpleCard(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  child: Column(
                    children: [
                      for (final r in rows)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                  width: 130,
                                  child: Text(r.$1, style: t.bodySmall)),
                              Expanded(
                                  child: Text(Fmt.text(r.$2),
                                      style: t.bodyMedium)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
        final missingBank = (c.bankAccountNumber ?? '').isEmpty ||
            (c.bankIfsc ?? '').isEmpty;

        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              SimpleCard(
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: AppColors.tonal,
                      foregroundColor: AppColors.primary,
                      backgroundImage: c.profilePhoto == null
                          ? null
                          : NetworkImage(AppConfig.mediaUrl(c.profilePhoto!)),
                      child: c.profilePhoto == null
                          ? Text(name.isEmpty ? '?' : name[0].toUpperCase(),
                              style: t.titleLarge)
                          : null,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name.isEmpty ? c.userEmail : name,
                              style: t.titleMedium),
                          Text('${c.employeeCode} - ${c.userEmail}',
                              style: t.bodySmall),
                        ],
                      ),
                    ),
                    StatusChip(c.verificationStatus),
                  ],
                ),
              ),
              if (missingBank) ...[
                const SizedBox(height: 12),
                SimpleCard(
                  color: AppColors.warningBg,
                  onTap: () => _edit(context, c, reload),
                  child: const Text(
                      'Add your bank details so the agency can pay you.'),
                ),
              ],
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => _edit(context, c, reload),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit profile'),
              ),
              section('Personal', [
                ('Mobile', c.phone),
                ('Date of birth', Fmt.date(c.dateOfBirth)),
                ('Gender', (c.gender ?? '').isEmpty ? null : Fmt.label(c.gender)),
                ('Languages', c.languages),
              ]),
              section('Address', [
                ('Address', c.address),
                ('Pincode', c.pincode),
              ]),
              section('Work', [
                ('Experience', c.experienceYears == null ? null : '${c.experienceYears} years'),
                ('Qualification', c.qualification),
                ('Skills', c.skills),
                ('Joining date', Fmt.date(c.joiningDate)),
                ('Registered by', c.createdByEmail),
              ]),
              section('Bank details', [
                ('Account holder', c.bankAccountHolder),
                ('Bank', c.bankName),
                ('Account no.', _masked(c.bankAccountNumber)),
                ('IFSC', c.bankIfsc),
                ('UPI ID', c.upiId),
              ]),
              section('Emergency contact', [
                ('Name', c.emergencyContactName),
                ('Number', c.emergencyContactNumber),
              ]),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => _password(context),
                icon: const Icon(Icons.lock_outline),
                label: const Text('Change password'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger),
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
