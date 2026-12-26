import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../models/caretakers/caretaker_model.dart';
import '../../models/request/auth_requests.dart';
import '../../models/request/caretaker_requests.dart';
import '../../models/user_model.dart';
import '../../utils/helpers.dart';
import '../../utils/validators.dart';
import '../../widgets/cards/profile_photo.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/dialogs/app_form_caretaker.dart';
import '../../widgets/dialogs/logout.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import '../shared/caretaker_resources.dart';
import '../shared/context_ext.dart';

class _ProfileData {
  const _ProfileData(this.user, this.caretaker, this.caretakerError);

  final UserModel user;
  final CaretakerModel? caretaker;
  final String? caretakerError;
}

class CaretakerProfileScreen extends StatefulWidget {
  const CaretakerProfileScreen({super.key});

  @override
  State<CaretakerProfileScreen> createState() => _CaretakerProfileScreenState();
}

enum _ProfileTab { account, settings }

class _CaretakerProfileScreenState extends State<CaretakerProfileScreen> {
  _ProfileTab _tab = _ProfileTab.account;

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

  Future<void> _edit(
      BuildContext context,
      UserModel user,
      Future<void> Function() reload,
      ) async {
    final auth = context.services.auth;
    final ok = await showAppForm(
      context,
      title: 'Edit Profile',
      accountProfileStyle: true,
      successTitle: 'Profile Updated Successfully!',
      submitLabel: 'Save Changes',
      fields: [
        FormFieldSpec('first_name', 'First name', initial: user.firstName),
        FormFieldSpec('last_name', 'Last name', initial: user.lastName),
        FormFieldSpec(
          'phone',
          'Phone number',
          type: FieldType.phone,
          initial: user.phone,
          validator: Validators.phone,
        ),
        FormFieldSpec(
          'email',
          'Email address',
          type: FieldType.email,
          initial: user.email,
        ),
      ],
      onSubmit: (values, _) =>
          auth.updateProfile(UpdateProfileRequest.fromForm(values)),
    );
    if (ok && context.mounted) await reload();
  }

  Future<void> _password(BuildContext context) async {
    final auth = context.services.auth;
    await showAppForm(
      context,
      title: 'Change Password',
      profileStyle: true,
      fields: const [
        FormFieldSpec(
          'old_password',
          'Current password',
          type: FieldType.password,
          required: true,
        ),
        FormFieldSpec(
          'new_password',
          'New password',
          type: FieldType.password,
          required: true,
          validator: Validators.newPassword,
        ),
        FormFieldSpec(
          'confirm_password',
          'Confirm new password',
          type: FieldType.password,
          required: true,
        ),
      ],
      onSubmit: (values, _) =>
          auth.changePassword(ChangePasswordRequest.fromForm(values)),
    );
  }

  void _openCaretakerProfile(
      BuildContext context,
      UserModel user,
      Future<void> Function() reload,
      ) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => _CaretakerDetailsScreen(
          user: user,
          onSaved: () async {
            if (context.mounted) await reload();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AsyncView<_ProfileData>(
      load: () => _load(context),
      builder: (context, data, reload) {
        final user = data.user;
        final caretaker = data.caretaker;
        return CaretakerProfileBackdrop(
          child: RefreshIndicator(
            onRefresh: reload,
            color: CaretakerProfileColors.primary,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 22),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 700),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _ProfileBanner(
                          user: user,
                          photo: caretaker?.profilePhoto,
                          onEdit: () => _edit(context, user, reload),
                        ),
                        if (caretaker != null) ...[
                          const SizedBox(height: 12),
                          _CaretakerProfileShortcut(
                            verificationStatus: caretaker.verificationStatus,
                            onTap: () =>
                                _openCaretakerProfile(context, user, reload),
                          ),
                        ],
                        const SizedBox(height: 12),
                        _surface(
                          pill: true,
                          child: Row(
                            children: [
                              Expanded(
                                flex: 6,
                                child: _tabButton(
                                  _ProfileTab.account,
                                  Icons.person_outline_rounded,
                                  'Account Details',
                                ),
                              ),
                              Expanded(
                                flex: 5,
                                child: _tabButton(
                                  _ProfileTab.settings,
                                  Icons.settings_outlined,
                                  'Settings',
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (_tab == _ProfileTab.account)
                          _accountDetails(user)
                        else
                          _settings(context, user, reload),
                        if (data.caretakerError != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: Text(data.caretakerError!),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _tabButton(_ProfileTab tab, IconData icon, String label) {
    const radius = BorderRadius.all(Radius.circular(20));
    final selected = _tab == tab;
    final foreground = selected ? Colors.white : CaretakerProfileColors.text;
    return Semantics(
      selected: selected,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: selected ? CaretakerProfileColors.buttonGradient : null,
          borderRadius: radius,
          boxShadow: selected ? CaretakerProfileColors.heroShadow : null,
        ),
        child: TextButton(
          onPressed: () => setState(() => _tab = tab),
          style: TextButton.styleFrom(
            foregroundColor: foreground,
            minimumSize: const Size(0, 40),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            shape: RoundedRectangleBorder(borderRadius: radius),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 17),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Container(
                width: 38,
                height: 2,
                decoration: BoxDecoration(
                  color: selected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _accountDetails(UserModel user) {
    return _surface(
      inset: 10,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _AccountInfoTile(
            icon: Icons.mail_outline_rounded,
            label: 'Email address',
            value: Tooltip(
              message: user.email,
              child: Text(
                user.email,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            emailVerified: user.isVerified,
          ),
          const SizedBox(height: 8),
          _AccountInfoTile(
            icon: Icons.call_outlined,
            label: 'Phone number',
            value: Text(Fmt.text(user.phone)),
          ),
          const SizedBox(height: 8),
          _AccountInfoTile(
            icon: Icons.badge_outlined,
            label: 'Account role',
            value: _pill(Fmt.label(user.role), compact: true),
          ),
        ],
      ),
    );
  }

  Widget _settings(
      BuildContext context,
      UserModel user,
      Future<void> Function() reload,
      ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _surface(
          inset: 10,
          child: Column(
            children: [
              _settingsTile(
                Icons.edit_outlined,
                'Edit Profile',
                    () => _edit(context, user, reload),
              ),
              const SizedBox(height: 8),
              _settingsTile(
                Icons.lock_outline_rounded,
                'Change Password',
                    () => _password(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _settingsTile(
          Icons.logout_rounded,
          'Log out',
              () => confirmLogout(context, profileStyle: true),
          danger: true,
        ),
      ],
    );
  }

  Widget _settingsTile(
      IconData icon,
      String label,
      VoidCallback onTap, {
        bool danger = false,
      }) {
    final color = danger
        ? CaretakerProfileColors.danger
        : CaretakerProfileColors.primaryDark;
    final radius = BorderRadius.circular(15);
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: danger
                ? const [Color(0xFFFCF8F9), Color(0xFFF3E9ED)]
                : const [
              CaretakerProfileColors.surface,
              CaretakerProfileColors.tonal,
            ],
          ),
          borderRadius: radius,
          border: Border.all(
            color: danger
                ? const Color(0xFFCCB4B9)
                : CaretakerProfileColors.border,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                if (danger)
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0E3E7),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(icon, size: 18, color: color),
                  )
                else
                  _ProfileIcon(icon, compact: true),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: danger ? color : CaretakerProfileColors.text,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _surface({
    required Widget child,
    double inset = 0,
    bool pill = false,
  }) {
    return Material(
      color: CaretakerProfileColors.surface,
      elevation: 3,
      shadowColor: CaretakerProfileColors.primary.withValues(alpha: .24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(pill ? 20 : 18),
        side: const BorderSide(color: CaretakerProfileColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: EdgeInsets.all(inset), child: child),
    );
  }
}

Future<bool> _showCaretakerEditor(
    BuildContext context,
    CaretakerModel caretaker,
    ) {
  final api = context.services.caretakers;
  return showAppForm(
    context,
    title: 'Edit Caretaker Profile',
    caretakerProfileStyle: true,
    successTitle: 'Profile Updated Successfully!',
    submitLabel: 'Save Changes',
    profilePhotoPath: caretaker.profilePhoto,
    fields: caretakerProfileFields(context.lookup, caretaker),
    onSubmit: (values, photo) =>
        api.updateMyProfile(MyProfileUpdateRequest.fromForm(values), photo),
  );
}

class _CaretakerProfileShortcut extends StatelessWidget {
  const _CaretakerProfileShortcut({
    required this.verificationStatus,
    required this.onTap,
  });

  final String verificationStatus;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(17);
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Caretaker Profile',
          style: textTheme.titleSmall?.copyWith(
            color: CaretakerProfileColors.text,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          'Professional & personal details',
          style: textTheme.bodySmall?.copyWith(
            color: CaretakerProfileColors.textMuted,
          ),
        ),
      ],
    );
    final actions = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _CaretakerVerification(verificationStatus),
        const SizedBox(height: 10),
        Ink(
          decoration: BoxDecoration(
            gradient: CaretakerProfileColors.buttonGradient,
            borderRadius: BorderRadius.circular(24),
            boxShadow: CaretakerProfileColors.heroShadow,
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(10, 5, 7, 5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    'View details',
                    style: textTheme.labelMedium?.copyWith(
                      fontSize: (textTheme.labelMedium?.fontSize ?? 12.0) - 1,
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 3),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 17,
                  color: Colors.white,
                ),
              ],
            ),
          ),
        ),
      ],
    );

    return Material(
      color: CaretakerProfileColors.surface,
      elevation: 4,
      shadowColor: CaretakerProfileColors.primary.withValues(alpha: .22),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: const BorderSide(
          color: CaretakerProfileColors.accentBorder,
          width: 1.25,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              CaretakerProfileColors.surface,
              CaretakerProfileColors.fieldFill,
            ],
          ),
        ),
        child: Semantics(
          button: true,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final leading = Row(
                    children: [
                      const _ProfileIcon(Icons.badge_outlined),
                      Container(
                        width: 1,
                        height: 34,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        color: CaretakerProfileColors.tonalBorder,
                      ),
                      Expanded(child: details),
                    ],
                  );
                  if (constraints.maxWidth < 255 ||
                      MediaQuery.textScalerOf(context).scale(16) > 20) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [leading, const SizedBox(height: 8), actions],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: leading),
                      const SizedBox(width: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 128),
                        child: actions,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CaretakerVerification extends StatelessWidget {
  const _CaretakerVerification(this.status);

  final String status;

  @override
  Widget build(BuildContext context) {
    final verified = status.trim().toUpperCase() == 'VERIFIED';
    return Tooltip(
      message: tr('Caretaker profile verification status'),
      child: verified
          ? const TonalPill(
        'Profile verified',
        icon: Icons.check_circle,
        foreground: CaretakerProfileColors.success,
        background: CaretakerProfileColors.successBg,
      )
          : StatusChip(status),
    );
  }
}

class _CaretakerDetailsScreen extends StatelessWidget {
  const _CaretakerDetailsScreen({required this.user, required this.onSaved});

  final UserModel user;
  final Future<void> Function() onSaved;

  @override
  Widget build(BuildContext context) {
    final api = context.services.caretakers;

    return Scaffold(
      backgroundColor: CaretakerProfileColors.background,
      appBar: const CaretakerProfileAppBar(
        'Caretaker Profile',
        icon: Icons.badge_outlined,
      ),
      body: CaretakerProfileBackdrop(
        child: AsyncView<CaretakerModel>(
          load: api.myProfile,
          builder: (context, caretaker, reload) {
            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: Column(
                  children: [
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: reload,
                        color: CaretakerProfileColors.primary,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                          children: [
                            _CaretakerIdentityCard(
                              caretaker: caretaker,
                              displayName: user.displayName,
                            ),
                            const SizedBox(height: 10),
                            _CaretakerDetailsSection(
                              title: 'Personal details',
                              icon: Icons.person_outline_rounded,
                              rows: [
                                (
                                Icons.person_outline_rounded,
                                'Gender',
                                Fmt.label(caretaker.gender),
                                ),
                                (
                                Icons.calendar_today_outlined,
                                'Date of birth',
                                Fmt.text(Fmt.date(caretaker.dateOfBirth)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            _CaretakerDetailsSection(
                              title: 'Professional details',
                              icon: Icons.work_outline_rounded,
                              rows: [
                                (
                                Icons.school_outlined,
                                'Qualification',
                                Fmt.text(caretaker.qualification),
                                ),
                                (
                                Icons.work_outline_rounded,
                                'Experience (years)',
                                '${caretaker.experienceYears ?? '-'}',
                                ),
                                (
                                Icons.fact_check_outlined,
                                'Skills',
                                Fmt.text(caretaker.skills),
                                ),
                                (
                                Icons.language_rounded,
                                'Languages',
                                Fmt.text(caretaker.languages),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            _CaretakerDetailsSection(
                              title: 'Contact details',
                              icon: Icons.location_on_outlined,
                              rows: [
                                (
                                Icons.location_on_outlined,
                                'Address',
                                Fmt.text(caretaker.address),
                                ),
                                (
                                Icons.pin_drop_outlined,
                                'Pincode',
                                Fmt.text(caretaker.pincode),
                                ),
                                (
                                Icons.call_outlined,
                                'Phone number',
                                Fmt.text(user.phone),
                                ),
                                (
                                Icons.mail_outline_rounded,
                                'Email address',
                                Fmt.text(user.email),
                                ),
                                (
                                Icons.contact_phone_outlined,
                                'Emergency contact',
                                Fmt.text(caretaker.emergencyContactName),
                                ),
                                (
                                Icons.call_outlined,
                                'Emergency number',
                                Fmt.text(caretaker.emergencyContactNumber),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    DecoratedBox(
                      decoration: const BoxDecoration(
                        color: CaretakerProfileColors.background,
                        border: Border(
                          top: BorderSide(
                            color: CaretakerProfileColors.tonalBorder,
                          ),
                        ),
                      ),
                      child: SafeArea(
                        top: false,
                        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                        child: ProfileActionButton(
                          leadingIcon: Icons.edit_outlined,
                          label: 'Edit Caretaker Profile',
                          onPressed: () async {
                            final saved = await _showCaretakerEditor(
                              context,
                              caretaker,
                            );
                            if (saved) {
                              await Future.wait([
                                if (context.mounted) reload(),
                                onSaved(),
                              ]);
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CaretakerIdentityCard extends StatelessWidget {
  const _CaretakerIdentityCard({
    required this.caretaker,
    required this.displayName,
  });

  final CaretakerModel caretaker;
  final String displayName;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final caretakerName = caretaker.userName.trim();

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            CaretakerProfileColors.primaryLight,
            CaretakerProfileColors.tonal,
            CaretakerProfileColors.fieldFill,
          ],
          stops: [0, .43, 1],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CaretakerProfileColors.tonalBorder),
        boxShadow: CaretakerProfileColors.cardShadow,
      ),
      child: CustomPaint(
        painter: const _ProfileWaves(),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: CaretakerProfileColors.surface,
                  border: Border.all(
                    color: CaretakerProfileColors.accentBorder,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: ProfilePhoto(path: caretaker.profilePhoto, radius: 32),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      caretakerName.isEmpty ? displayName : caretakerName,
                      style: textTheme.titleMedium?.copyWith(
                        color: CaretakerProfileColors.text,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 8,
                      runSpacing: 5,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _pill(
                          Fmt.text(caretaker.employeeCode),
                          icon: Icons.badge_outlined,
                        ),
                        _CaretakerVerification(caretaker.verificationStatus),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CaretakerDetailsSection extends StatelessWidget {
  const _CaretakerDetailsSection({
    required this.title,
    required this.icon,
    required this.rows,
  });

  final String title;
  final IconData icon;
  final List<(IconData, String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      color: CaretakerProfileColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: CaretakerProfileColors.tonalBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(11, 11, 11, 7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CaretakerProfileSectionHeading(title: title, icon: icon),
            const SizedBox(height: 3),
            for (final (index, (rowIcon, label, value)) in rows.indexed) ...[
              if (index > 0)
                const Padding(
                  padding: EdgeInsetsDirectional.only(start: 46),
                  child: Divider(
                    height: 1,
                    color: CaretakerProfileColors.tonalBorder,
                  ),
                ),
              _DetailRow(
                icon: rowIcon,
                label: label,
                value: label == 'Skills' || label == 'Languages'
                    ? _CaretakerTags(value)
                    : Text(value),
                compact: true,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CaretakerTags extends StatelessWidget {
  const _CaretakerTags(this.value);

  final String value;

  @override
  Widget build(BuildContext context) {
    final tags = value
        .split(RegExp(r'[,\n]+'))
        .map((tag) => tag.trim())
        .where((tag) => tag.isNotEmpty)
        .toList();
    if (tags.length <= 1) return Text(value);
    return Wrap(
      spacing: 5,
      runSpacing: 5,
      children: [for (final tag in tags) _pill(tag)],
    );
  }
}

class _ProfileBanner extends StatelessWidget {
  const _ProfileBanner({
    required this.user,
    required this.photo,
    required this.onEdit,
  });

  final UserModel user;
  final String? photo;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nameStyle = theme.textTheme.titleLarge?.copyWith(
      fontWeight: FontWeight.w800,
      fontSize: 18,
      color: CaretakerProfileColors.text,
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Flexible(child: Text(user.displayName, style: nameStyle)),
            if (user.isVerified) ...[
              const SizedBox(width: 6),
              Icon(
                Icons.verified_rounded,
                color: CaretakerProfileColors.primary,
                size: 22,
                semanticLabel: tr('Verified email'),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.mail_outline_rounded,
              size: 17,
              color: CaretakerProfileColors.primaryDark,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                user.email,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: CaretakerProfileColors.text,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: CaretakerProfileColors.headerGradient,
            borderRadius: BorderRadius.circular(30),
          ),
          child: _pill(
            Fmt.label(user.role),
            color: Colors.white,
            icon: Icons.shield_outlined,
          ),
        ),
      ],
    );
    final avatarBase = Container(
      width: 82,
      height: 82,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: .38),
        border: Border.all(color: Colors.white.withValues(alpha: .78)),
        boxShadow: CaretakerProfileColors.heroShadow,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              CaretakerProfileColors.primaryLight,
              CaretakerProfileColors.primaryDark,
            ],
          ),
          border: Border.all(color: Colors.white, width: 4),
        ),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: photo?.trim().isNotEmpty == true
              ? ProfilePhoto(path: photo, radius: 30)
              : const Icon(Icons.person_rounded, color: Colors.white, size: 46),
        ),
      ),
    );
    final avatar = Stack(
      clipBehavior: Clip.none,
      children: [
        avatarBase,
        Positioned(
          right: 0,
          bottom: 0,
          child: Material(
            color: CaretakerProfileColors.primary,
            shape: const CircleBorder(
              side: BorderSide(color: Colors.white, width: 2),
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onEdit,
              child: Tooltip(
                message: tr('Edit Profile'),
                child: Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(
                    Icons.edit_outlined,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: CaretakerProfileColors.heroShadow,
      ),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white, width: 2),
          gradient: const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              CaretakerProfileColors.tonalBorder,
              Colors.white,
              CaretakerProfileColors.tonal,
            ],
          ),
        ),
        child: CustomPaint(
          painter: const _ProfileBannerWaves(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 17),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
                if (constraints.maxWidth < 218 || scale >= 1.35) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [avatar, const SizedBox(height: 12), details],
                  );
                }
                return Row(
                  children: [
                    avatar,
                    const SizedBox(width: 14),
                    Expanded(child: details),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileBannerWaves extends CustomPainter {
  const _ProfileBannerWaves();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bounds = Offset.zero & size;
    const wave = LinearGradient(
      colors: [
        CaretakerProfileColors.primaryDark,
        CaretakerProfileColors.primaryLight,
      ],
    );
    final top = Path()
      ..lineTo(w * .36, 0)
      ..cubicTo(w * .18, h * .34, w * .16, h * .58, 0, h * .92)
      ..close();
    canvas.drawPath(top, Paint()..shader = wave.createShader(bounds));
    final light = Path()
      ..moveTo(w * .49, h)
      ..cubicTo(w * .66, h * .81, w * .73, h * .98, w, h * .42)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(light, Paint()..color = CaretakerProfileColors.tonalBorder);
    final dark = Path()
      ..moveTo(w * .71, h)
      ..cubicTo(w * .82, h * .94, w * .87, h * .84, w, h * .75)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(dark, Paint()..shader = wave.createShader(bounds));
  }

  @override
  bool shouldRepaint(covariant _ProfileBannerWaves oldDelegate) => false;
}

class _AccountInfoTile extends StatelessWidget {
  const _AccountInfoTile({
    required this.icon,
    required this.label,
    required this.value,
    this.emailVerified,
  });

  final IconData icon;
  final String label;
  final Widget value;
  final bool? emailVerified;

  @override
  Widget build(BuildContext context) {
    final verified = emailVerified;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            CaretakerProfileColors.surface,
            CaretakerProfileColors.tonal,
          ],
        ),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: CaretakerProfileColors.tonalBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            _ProfileIcon(icon, compact: true),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      color: CaretakerProfileColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 3),
                  DefaultTextStyle.merge(
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: CaretakerProfileColors.text,
                    ),
                    child: verified == null
                        ? value
                        : LayoutBuilder(
                      builder: (context, constraints) => Row(
                        children: [
                          Expanded(child: value),
                          const SizedBox(width: 8),
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: constraints.maxWidth * .45,
                            ),
                            child: _pill(
                              verified ? 'Verified' : 'Not verified',
                              icon: verified
                                  ? Icons.check_circle
                                  : Icons.cancel,
                              color: verified
                                  ? CaretakerProfileColors.success
                                  : CaretakerProfileColors.danger,
                              compact: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.compact = false,
  });

  final IconData icon;
  final String label;
  final Widget value;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
      child: Row(
        children: [
          _ProfileIcon(icon, compact: compact),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: CaretakerProfileColors.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                DefaultTextStyle.merge(
                  style: const TextStyle(
                    fontSize: 14,
                    color: CaretakerProfileColors.text,
                    fontWeight: FontWeight.w700,
                  ),
                  child: value,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileIcon extends StatelessWidget {
  const _ProfileIcon(this.icon, {this.compact = false});

  final IconData icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: compact ? 34 : 40,
      height: compact ? 34 : 40,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            CaretakerProfileColors.fieldFill,
            CaretakerProfileColors.tonalBorder,
          ],
        ),
        borderRadius: BorderRadius.circular(11),
        boxShadow: compact ? null : CaretakerProfileColors.cardShadow,
      ),
      child: Icon(
        icon,
        size: compact ? 18 : 22,
        color: CaretakerProfileColors.primaryDark,
      ),
    );
  }
}

Widget _pill(
    String label, {
      Color color = CaretakerProfileColors.primaryDark,
      IconData? icon,
      bool compact = false,
    }) {
  return DecoratedBox(
    decoration: ShapeDecoration(
      shape: const StadiumBorder(),
      color: color.withValues(alpha: .13),
    ),
    child: Padding(
      padding: compact
          ? const EdgeInsets.symmetric(horizontal: 5, vertical: 2)
          : const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 11 : 15, color: color),
            SizedBox(width: compact ? 3 : 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: compact ? 1 : null,
              overflow: compact ? TextOverflow.ellipsis : null,
              style: TextStyle(
                color: color,
                fontSize: compact ? 10.5 : 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ProfileWaves extends CustomPainter {
  const _ProfileWaves();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final light = Path()
      ..moveTo(0, h * .86)
      ..cubicTo(w * .15, h * .4, w * .25, h * 1.12, w * .52, h)
      ..cubicTo(w * .74, h * .88, w * .89, h * .43, w * .93, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(light, Paint()..color = const Color(0x49A188BD));
    final ribbon = Path()
      ..moveTo(w * .47, h)
      ..cubicTo(w * .70, h * .94, w * .83, h * .55, w, h * .44)
      ..lineTo(w, h * .60)
      ..cubicTo(w * .83, h * .65, w * .73, h * .99, w * .58, h)
      ..close();
    canvas.drawPath(ribbon, Paint()..color = const Color(0x72DCCDE7));
  }

  @override
  bool shouldRepaint(covariant _ProfileWaves oldDelegate) => false;
}
