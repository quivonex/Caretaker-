import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../models/request/auth_requests.dart';
import '../../models/user_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../utils/validators.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/logout.dart';
import '../../widgets/navigation/nav_item.dart';
import '../../widgets/simple/simple_design.dart'
    show
        IconTile,
        ProfileHeaderCard,
        ProfileMenu,
        ProfileMenuItem,
        SimpleCard,
        SimpleSectionTitle;
import '../../widgets/text_fields/form_field_spec.dart';
import 'context_ext.dart';
import 'documents_section.dart';

/// Profile of the signed in user (customer): account details, edit
/// profile, password, documents and log out.
class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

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
    final services = context.services;
    return AsyncView<UserModel>(
      load: services.auth.profile,
      builder: (context, user, reload) {
        final t = Theme.of(context).textTheme;
        Widget row(IconData icon, String label, String value) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Icon(icon, size: 20, color: AppColors.textMuted),
                  const SizedBox(width: 12),
                  SizedBox(width: 110, child: Text(label, style: t.bodySmall)),
                  Expanded(
                      child: Text(value,
                          style: t.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w600))),
                ],
              ),
            );
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              ProfileHeaderCard(
                name: user.displayName,
                role: Fmt.label(user.role),
                chip: StatusChip(user.isVerified ? 'VERIFIED' : 'PENDING'),
              ),
              const SimpleSectionTitle('Account details'),
              SimpleCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Column(
                  children: [
                    row(Icons.mail_outline_rounded, 'Email', user.email),
                    const Divider(height: 1),
                    row(Icons.phone_outlined, 'Mobile', Fmt.text(user.phone)),
                    const Divider(height: 1),
                    row(Icons.verified_user_outlined, 'Email verified',
                        Fmt.yesNo(user.isVerified)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              ProfileMenu([
                ProfileMenuItem(Icons.person_rounded, 'Edit Profile',
                    () async {
                  final saved = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute<bool>(
                        builder: (_) => EditProfilePage(user: user)),
                  );
                  if (saved == true) await reload();
                }),
                if (context.isCustomer)
                  ProfileMenuItem(Icons.personal_injury_outlined,
                      'My Patients', () => goTo(context, '/patients')),
                ProfileMenuItem(Icons.lock_rounded, 'Change Password',
                    () => _password(context)),
                ProfileMenuItem(Icons.logout_rounded, 'Logout',
                    () => confirmLogout(context),
                    danger: true),
              ]),
              const SimpleSectionTitle('Documents'),
              const DocumentsSection(),
            ],
          ),
        );
      },
    );
  }
}

/// Simple full page editor for name and mobile number.
class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key, required this.user});

  final UserModel user;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _form = GlobalKey<FormState>();
  late final _first = TextEditingController(text: widget.user.firstName);
  late final _last = TextEditingController(text: widget.user.lastName);
  late final _phone = TextEditingController(text: widget.user.phone ?? '');
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final msg = await context.services.auth
          .updateProfile(UpdateProfileRequest.fromForm(<String, dynamic>{
        'first_name': _first.text.trim(),
        'last_name': _last.text.trim(),
        if (_phone.text.trim().isNotEmpty) 'phone': _phone.text.trim(),
      }));
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(msg)));
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Something went wrong.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final name = '${_first.text} ${_last.text}'.trim();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Edit profile')),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: CircleAvatar(
                  radius: 40,
                  backgroundColor: AppColors.tonal,
                  foregroundColor: AppColors.primaryDark,
                  child: Text(
                    (name.isEmpty ? widget.user.email : name)[0].toUpperCase(),
                    style: const TextStyle(
                        fontSize: 30, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(child: Text(widget.user.email, style: t.bodySmall)),
              const SizedBox(height: 18),
              SimpleCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      const IconTile(Icons.person_outline, size: 36),
                      const SizedBox(width: 10),
                      Text('Personal details', style: t.titleSmall),
                    ]),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _first,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                          labelText: tr('First name'),
                          prefixIcon: Icon(Icons.person_outline)),
                      validator: trValidator((v) =>
                          (v ?? '').trim().isEmpty ? 'Required' : null),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _last,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                          labelText: tr('Last name'),
                          prefixIcon: Icon(Icons.badge_outlined)),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      decoration: InputDecoration(
                          labelText: tr('Mobile number'),
                          counterText: '',
                          prefixIcon: Icon(Icons.phone_outlined)),
                      validator: trValidator((v) => (v ?? '').trim().isEmpty
                          ? null
                          : Validators.phone(v!.trim())),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: widget.user.email,
                      enabled: false,
                      decoration: InputDecoration(
                          labelText: tr('Email (cannot be changed)'),
                          prefixIcon: Icon(Icons.mail_outline_rounded)),
                    ),
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: AppColors.danger)),
              ],
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.check_rounded),
                label: Text(_saving ? 'Saving...' : 'Save changes'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
