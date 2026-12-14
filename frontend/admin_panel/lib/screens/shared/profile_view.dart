import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../models/caretakers/caretaker_model.dart';
import '../../models/request/auth_requests.dart';
import '../../models/request/caretaker_requests.dart';
import '../../models/user_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../utils/validators.dart';
import '../../widgets/app_bars/page_header.dart';
import '../../widgets/app_bars/section_header.dart';
import '../../widgets/cards/identity_header.dart';
import '../../widgets/cards/info_card.dart';
import '../../widgets/common/app_scope.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/logout_dialog.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import 'caretaker_resources.dart';
import 'context_ext.dart';

class _ProfileData {
  const _ProfileData(this.user, this.caretaker, this.caretakerError);

  final UserModel user;
  final CaretakerModel? caretaker;
  final String? caretakerError;
}

/// Account details for every role; caretakers also see their care profile.
class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  Future<_ProfileData> _load(BuildContext context) async {
    final services = context.services;
    final isCaretaker = context.isCaretaker;
    final user = await services.auth.profile();
    CaretakerModel? caretaker;
    String? error;
    if (isCaretaker) {
      try {
        caretaker = await services.caretakers.myProfile();
      } on ApiException catch (e) {
        if (!e.isNotFound) rethrow;
        error =
            'Your caretaker profile has not been created yet. Please contact your administrator.';
      }
    }
    return _ProfileData(user, caretaker, error);
  }

  Future<void> _edit(BuildContext context, UserModel user,
      Future<void> Function() reload) async {
    final auth = context.services.auth;
    final ok = await showAppForm(
      context,
      title: 'Edit profile',
      fields: [
        FormFieldSpec('first_name', 'First name', initial: user.firstName),
        FormFieldSpec('last_name', 'Last name', initial: user.lastName),
        FormFieldSpec('phone', 'Phone',
            type: FieldType.phone,
            initial: user.phone,
            validator: Validators.phone),
      ],
      onSubmit: (values, _) =>
          auth.updateProfile(UpdateProfileRequest.fromForm(values)),
    );
    if (ok) await reload();
  }

  Future<void> _password(BuildContext context) async {
    final auth = context.services.auth;
    await showAppForm(
      context,
      title: 'Change password',
      fields: const [
        FormFieldSpec('old_password', 'Current password',
            type: FieldType.password, required: true),
        FormFieldSpec('new_password', 'New password',
            type: FieldType.password,
            required: true,
            validator: Validators.password),
        FormFieldSpec('confirm_password', 'Confirm new password',
            type: FieldType.password, required: true),
      ],
      onSubmit: (values, _) =>
          auth.changePassword(ChangePasswordRequest.fromForm(values)),
    );
  }

  Future<void> _editCaretaker(BuildContext context, CaretakerModel c,
      Future<void> Function() reload) async {
    final api = context.services.caretakers;
    final ok = await showAppForm(
      context,
      title: 'Edit caretaker profile',
      fields: caretakerProfileFields(context.lookup, c),
      onSubmit: (values, photo) =>
          api.updateMyProfile(MyProfileUpdateRequest.fromForm(values), photo),
    );
    if (ok) await reload();
  }

  @override
  Widget build(BuildContext context) {
    return AsyncView<_ProfileData>(
      load: () => _load(context),
      builder: (context, data, reload) {
        final user = data.user;
        final caretaker = data.caretaker;
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView(
              padding: pagePadding(context),
              children: [
                const SectionPageHeader(),
                IdentityHeader(
                  name: user.displayName,
                  email: user.email,
                  role: Fmt.label(user.role),
                  photoPath: caretaker?.profilePhoto,
                ),
                const SizedBox(height: 16),
                InfoCard(title: 'Account', rows: [
                  MapEntry('Name', user.displayName),
                  MapEntry('Email', user.email),
                  MapEntry('Phone', Fmt.text(user.phone)),
                  MapEntry('Role', Fmt.label(user.role)),
                  MapEntry('Email verified', Fmt.yesNo(user.isVerified)),
                ]),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit profile'),
                      onPressed: () => _edit(context, user, reload),
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.password),
                      label: const Text('Change password'),
                      onPressed: () => _password(context),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.danger),
                      icon: const Icon(Icons.logout),
                      label: const Text('Logout'),
                      onPressed: () async {
                        final session = AppScope.of(context).session;
                        if (await confirmLogout(context)) {
                          await session.logout();
                        }
                      },
                    ),
                  ],
                ),
                if (data.caretakerError != null) ...[
                  const SizedBox(height: 16),
                  Text(data.caretakerError!),
                ],
                if (caretaker != null) ...[
                  SectionHeader('Caretaker profile',
                      trailing: StatusChip(caretaker.verificationStatus)),
                  InfoCard(rows: [
                    MapEntry('Employee code', caretaker.employeeCode),
                    MapEntry('Gender', Fmt.label(caretaker.gender)),
                    MapEntry('Date of birth',
                        Fmt.text(Fmt.date(caretaker.dateOfBirth))),
                    MapEntry(
                        'Qualification', Fmt.text(caretaker.qualification)),
                    MapEntry('Experience (years)',
                        '${caretaker.experienceYears ?? '-'}'),
                    MapEntry('Skills', Fmt.text(caretaker.skills)),
                    MapEntry('Languages', Fmt.text(caretaker.languages)),
                    MapEntry('Address', Fmt.text(caretaker.address)),
                    MapEntry('Pincode', Fmt.text(caretaker.pincode)),
                    MapEntry('Emergency contact',
                        Fmt.text(caretaker.emergencyContactName)),
                    MapEntry('Emergency number',
                        Fmt.text(caretaker.emergencyContactNumber)),
                  ]),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit caretaker profile'),
                      onPressed: () =>
                          _editCaretaker(context, caretaker, reload),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
