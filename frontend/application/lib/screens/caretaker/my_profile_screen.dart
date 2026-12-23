import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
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
import '../../widgets/navigation/nav_item.dart';
import '../../widgets/simple/motion.dart';
import '../../widgets/simple/simple_design.dart'
    show
        IconTile,
        ProfileHeaderCard,
        ProfileMenu,
        ProfileMenuItem,
        SimpleCard,
        SimpleSectionTitle;
import '../../widgets/text_fields/form_field_spec.dart';
import '../shared/context_ext.dart';
import '../../utils/input_formatters.dart';
import '../shared/documents_section.dart';
import '../shared/options.dart';
import '../shared/payout_pay.dart';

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
            type: FieldType.date,
            required: true,
            initial: c.dateOfBirth,
            validator: Validators.caretakerDob,
            helper: 'Caretakers must be 18 to 45 years old.'),
        FormFieldSpec('aadhaar_number', 'Aadhaar card number',
            type: FieldType.phone,
            required: true,
            initial: c.aadhaarNumber,
            maxLength: 12,
            formatters: [digitsOnly],
            validator: Validators.aadhaar),
        FormFieldSpec('is_addicted', 'Addiction (alcohol, tobacco, drugs)',
            type: FieldType.dropdown,
            required: true,
            initial: c.isAddicted,
            options: addictionOptions),
        FormFieldSpec('gender', 'Gender',
            type: FieldType.dropdown,
            initial: (c.gender ?? '').isEmpty ? null : c.gender,
            options: choiceOptions(Choices.gender)),
        FormFieldSpec('address', 'Address',
            type: FieldType.multiline, required: true, initial: c.address),
        ...lookup.locationFields(
            withPincode: true,
            pincode: c.pincode,
            state: c.state,
            district: c.district,
            taluka: c.taluka,
            village: c.village),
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
      ],
      onSubmit: (values, photo) =>
          api.updateMyProfileValues(values, photo),
    );
    if (ok) await reload();
  }

  /// Bank account + UPI ID; the admin pays to these.
  Future<void> _bank(BuildContext context, CaretakerModel c,
      Future<void> Function() reload) async {
    final api = context.services.caretakers;
    final ok = await showAppForm(
      context,
      title: 'Bank details & UPI',
      fields: [
        FormFieldSpec('upi_id', 'UPI ID',
            initial: c.upiId,
            validator: Validators.upi,
            formatters: [UpiFormatter()],
            helper: 'e.g. 9876543210@ybl. A QR code is made from it so '
                'your admin can pay you.'),
        FormFieldSpec('bank_account_holder', 'Account holder name',
            initial: c.bankAccountHolder),
        FormFieldSpec('bank_name', 'Bank name', initial: c.bankName),
        FormFieldSpec('bank_account_number', 'Account number',
            type: FieldType.integer,
            initial: c.bankAccountNumber,
            validator: Validators.accountNumber,
            formatters: [digitsOnly],
            maxLength: 18),
        FormFieldSpec('bank_ifsc', 'IFSC code',
            initial: c.bankIfsc,
            validator: Validators.ifsc,
            formatters: [IfscFormatter()],
            maxLength: 11,
            helper: 'Capital letters are added automatically, e.g. SBIN0001234'),
      ],
      onSubmit: (values, _) => api.updateMyProfileValues(values, null),
    );
    if (ok) await reload();
  }

  /// Non-criminal (police) certificate: number + file.
  Future<void> _certificate(BuildContext context, CaretakerModel c,
      Future<void> Function() reload) async {
    final api = context.services.caretakers;
    final ok = await showAppForm(
      context,
      title: 'Non-criminal certificate',
      fields: [
        FormFieldSpec('police_certificate_number', 'Certificate number',
            initial: c.policeCertificateNumber),
        FormFieldSpec('police_certificate', 'Certificate (photo or PDF)',
            type: FieldType.file,
            required: (c.policeCertificate ?? '').isEmpty,
            helper: 'Police verification / character certificate.'),
      ],
      onSubmit: (values, file) => api.uploadPoliceCertificate(values, file),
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
                              Padding(
                                padding: const EdgeInsets.only(right: 10),
                                child: IconTile(iconForLabel(r.$1),
                                    size: 28,
                                    color: Accents.all[
                                        rows.indexOf(r) % Accents.all.length]),
                              ),
                              SizedBox(
                                  width: 110,
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 5),
                                    child: Text(r.$1, style: t.bodySmall),
                                  )),
                              Expanded(
                                  child: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(Fmt.text(r.$2),
                                    style: t.bodyMedium?.copyWith(
                                        color: AppColors.text,
                                        fontWeight: FontWeight.w500)),
                              )),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
        final missingChecks = (c.aadhaarNumber ?? '').isEmpty ||
            (c.policeCertificate ?? '').isEmpty ||
            c.isAddicted == null;
        final missingBank = (c.upiId ?? '').isEmpty &&
            ((c.bankAccountNumber ?? '').isEmpty || (c.bankIfsc ?? '').isEmpty);

        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              ProfileHeaderCard(
                name: name.isEmpty ? c.userEmail : name,
                role: 'Caretaker - ${c.employeeCode}',
                photo: c.profilePhoto == null
                    ? null
                    : NetworkImage(AppConfig.mediaUrl(c.profilePhoto!)),
                chip: StatusChip(c.verificationStatus),
              ),
              if (missingChecks) ...[
                const SizedBox(height: 12),
                SimpleCard(
                  color: AppColors.warningBg,
                  onTap: () => (c.aadhaarNumber ?? '').isEmpty ||
                          c.isAddicted == null
                      ? _edit(context, c, reload)
                      : _certificate(context, c, reload),
                  child: const Text('Add your Aadhaar number, addiction '
                      'details and non-criminal certificate to get verified.'),
                ),
              ],
              if (missingBank) ...[
                const SizedBox(height: 12),
                SimpleCard(
                  color: AppColors.warningBg,
                  onTap: () => _bank(context, c, reload),
                  child: const Text(
                      'Add your UPI ID and bank details so your admin can pay you.'),
                ),
              ],
              const SizedBox(height: 12),
              ProfileMenu([
                ProfileMenuItem(Icons.person_rounded, 'My Profile',
                    () => _edit(context, c, reload)),
                ProfileMenuItem(Icons.account_balance_rounded,
                    'Bank details & UPI', () => _bank(context, c, reload)),
                ProfileMenuItem(Icons.verified_user_rounded,
                    'Non-criminal certificate',
                    () => _certificate(context, c, reload)),
                ProfileMenuItem(Icons.event_available_rounded, 'My Attendance',
                    () => switchTab(context, '/attendance')),
                ProfileMenuItem(Icons.bar_chart_rounded, 'My Performance',
                    () => goTo(context, '/performance')),
                ProfileMenuItem(Icons.lock_rounded, 'Change Password',
                    () => _password(context)),
                ProfileMenuItem(Icons.logout_rounded, 'Logout',
                    () => confirmLogout(context),
                    danger: true),
              ]),
              section('Personal', [
                ('Mobile', c.phone),
                ('Date of birth', Fmt.date(c.dateOfBirth)),
                ('Age', c.age == null ? null : '${c.age} years'),
                ('Aadhaar', c.aadhaarMasked),
                ('Addiction', addictionLabel(c.isAddicted)),
                ('Non-criminal cert.',
                    (c.policeCertificate ?? '').isEmpty
                        ? 'Not uploaded'
                        : 'Uploaded${(c.policeCertificateNumber ?? '').isEmpty ? '' : ' - ${c.policeCertificateNumber}'}'),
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
              if ((c.upiId ?? '').isNotEmpty) ...[
                const SimpleSectionTitle('My UPI QR'),
                UpiQrCard(
                  link: upiPayLink(c.upiId!, name.isEmpty ? c.userEmail : name),
                  upiId: c.upiId!,
                  size: 170,
                ),
              ],
              const SimpleSectionTitle('Documents'),
              const DocumentsSection(),
              section('Emergency contact', [
                ('Name', c.emergencyContactName),
                ('Number', c.emergencyContactNumber),
              ]),
            ],
          ),
        );
      },
    );
  }
}
