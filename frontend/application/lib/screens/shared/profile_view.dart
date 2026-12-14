import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../models/caretakers/caretaker_model.dart';
import '../../models/request/auth_requests.dart';
import '../../models/request/caretaker_requests.dart';
import '../../models/user_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../utils/validators.dart';
import '../../widgets/app_bars/section_header.dart';
import '../../widgets/cards/info_card.dart';
import '../../widgets/cards/premium_card.dart';
import '../../widgets/cards/profile_photo.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/icon_badge.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/logout.dart';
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
        error = 'Your caretaker profile has not been created yet. Please contact your administrator.';
      }
    }
    return _ProfileData(user, caretaker, error);
  }

  Future<void> _edit(BuildContext context, UserModel user,
      Future<void> Function() reload) async {
    final auth = context.services.auth;
    final message = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _FloatingProfileDialog(
        user: user,
        onSave: (values) =>
            auth.updateProfile(UpdateProfileRequest.fromForm(values)),
      ),
    );
    if (message != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      await reload();
    }
  }

  Future<void> _password(BuildContext context) async {
    final auth = context.services.auth;
    final message = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _FloatingPasswordDialog(
        onSave: (values) =>
            auth.changePassword(ChangePasswordRequest.fromForm(values)),
      ),
    );
    if (message != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  Future<void> _editCaretaker(BuildContext context, CaretakerModel c,
      Future<void> Function() reload) async {
    final api = context.services.caretakers;
    final ok = await showAppForm(
      context,
      title: 'Edit caretaker profile',
      fields: caretakerProfileFields(context.lookup, c),
      onSubmit: (values, photo) => api.updateMyProfile(MyProfileUpdateRequest.fromForm(values), photo),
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
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              _ExecutiveProfileBanner(
                user: user,
                photo: caretaker?.profilePhoto,
                initials: _initials(user.displayName),
              ),
              const SectionHeader('Account details'),
              InfoCard(rows: [
                MapEntry('Email address', user.email),
                MapEntry('Phone number', Fmt.text(user.phone)),
                MapEntry('Account role', Fmt.label(user.role)),
                MapEntry('Email verified', Fmt.yesNo(user.isVerified)),
              ]),
              const SectionHeader('Settings'),
              _gradientButton(Icons.edit_outlined, 'Edit profile',
                      () => _edit(context, user, reload),
                  const [Color(0xFF1F3B43), Color(0xFF32636F)]),
              const SizedBox(height: 10),
              _gradientButton(Icons.lock_outline_rounded, 'Change password',
                      () => _password(context),
                  const [Color(0xFF2A535E), Color(0xFF467680)], outline: true),
              if (caretaker != null) ...[
                const SizedBox(height: 10),
                PremiumCard(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: _tile(Icons.medical_information_outlined,
                      'Edit caretaker profile',
                          () => _editCaretaker(context, caretaker, reload)),
                ),
              ],
              if (data.caretakerError != null) ...[
                const SizedBox(height: 16),
                Text(data.caretakerError!),
              ],
              if (caretaker != null) ...[
                SectionHeader('Caretaker profile', trailing: StatusChip(caretaker.verificationStatus)),
                InfoCard(rows: [
                  MapEntry('Employee code', caretaker.employeeCode),
                  MapEntry('Gender', Fmt.label(caretaker.gender)),
                  MapEntry('Date of birth', Fmt.text(Fmt.date(caretaker.dateOfBirth))),
                  MapEntry('Qualification', Fmt.text(caretaker.qualification)),
                  MapEntry('Experience (years)', '${caretaker.experienceYears ?? '-'}'),
                  MapEntry('Skills', Fmt.text(caretaker.skills)),
                  MapEntry('Languages', Fmt.text(caretaker.languages)),
                  MapEntry('Address', Fmt.text(caretaker.address)),
                  MapEntry('Pincode', Fmt.text(caretaker.pincode)),
                  MapEntry('Emergency contact', Fmt.text(caretaker.emergencyContactName)),
                  MapEntry('Emergency number', Fmt.text(caretaker.emergencyContactNumber)),
                ]),
              ],
              SizedBox(height: caretaker == null && data.caretakerError == null ? 10 : 18),
              _gradientButton(Icons.logout_rounded, 'Log out',
                      () => confirmLogout(context),
                  const [Color(0xFF975C66), Color(0xFFC8959A)], danger: true),
              const SizedBox(height: 14),
              Center(
                child: Text('Pull down to refresh your profile',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSubtle)),
              ),
            ],
          ),
        );
      },
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  Widget _gradientButton(IconData icon, String label, VoidCallback onTap,
      List<Color> colors, {bool outline = false, bool danger = false}) {
    final foreground = danger ? const Color(0xFF884D55) : outline ? AppColors.primaryDark : Colors.white;
    final radius = BorderRadius.circular(13);
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 48),
      decoration: BoxDecoration(
        gradient: outline || danger ? null : LinearGradient(colors: colors, begin: Alignment.bottomLeft, end: Alignment.topRight),
        color: danger ? const Color(0xFFF5EBED) : outline ? const Color(0xFFF3F7F8) : null,
        border: outline ? Border.all(color: AppColors.primary, width: 1.2) : null,
        borderRadius: radius,
        boxShadow: outline || danger ? null : [BoxShadow(color: colors.first.withValues(alpha: 0.20), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: TextButton.icon(
          onPressed: onTap,
          icon: Icon(icon, size: 21),
          label: Text(label, textAlign: TextAlign.center),
          style: TextButton.styleFrom(
            foregroundColor: foreground,
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            shape: RoundedRectangleBorder(borderRadius: radius),
            textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),

      ),
    );
  }

  Widget _tile(IconData icon, String label, VoidCallback onTap,
      {Color color = AppColors.primary}) => ListTile(
    leading: IconBadge(icon, color: color, size: 40),
    title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );
}

/// Compact account editor. Only the Edit profile action uses this dialog.
class _FloatingProfileDialog extends StatefulWidget {
  const _FloatingProfileDialog({required this.user, required this.onSave});

  final UserModel user;
  final Future<String> Function(Map<String, dynamic>) onSave;

  @override
  State<_FloatingProfileDialog> createState() => _FloatingProfileDialogState();
}

class _FloatingProfileDialogState extends State<_FloatingProfileDialog> {
  static const _navy = Color(0xFF22414B);
  static const _blue = Color(0xFF326370);
  static const _border = Color(0xFFAFC0C4);
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _first;
  late final TextEditingController _last;
  late final TextEditingController _phone;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _first = TextEditingController(text: widget.user.firstName);
    _last = TextEditingController(text: widget.user.lastName);
    _phone = TextEditingController(text: widget.user.phone ?? '');
  }

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _phone.dispose();
    super.dispose();
  }

  String get _name {
    final value = '${_first.text.trim()} ${_last.text.trim()}'.trim();
    return value.isEmpty ? widget.user.email : value;
  }

  String get _initials {
    final parts = _name.split(RegExp(r'\s+'));
    return parts.take(2).where((p) => p.isNotEmpty)
        .map((p) => String.fromCharCode(p.runes.first)).join().toUpperCase();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() { _saving = true; _error = null; });
    final first = _first.text.trim();
    final last = _last.text.trim();
    final phone = _phone.text.trim();
    try {
      final message = await widget.onSave(<String, dynamic>{
        if (first.isNotEmpty || widget.user.firstName.isNotEmpty)
          'first_name': first,
        if (last.isNotEmpty || widget.user.lastName.isNotEmpty)
          'last_name': last,
        if (phone.isNotEmpty) 'phone': phone,
      });
      if (!mounted) return;
      setState(() => _saving = false);
      Navigator.of(context).pop(message);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() { _saving = false; _error = e.message; });
    } catch (_) {
      if (!mounted) return;
      setState(() { _saving = false; _error = 'Something went wrong. Please try again.'; });
    }
  }

  Widget _field(String label, IconData icon, TextEditingController controller,
      {bool phone = false}) {
    return TextFormField(
      controller: controller,
      enabled: !_saving,
      keyboardType: phone ? TextInputType.phone : TextInputType.name,
      textCapitalization: phone ? TextCapitalization.none : TextCapitalization.words,
      textInputAction: phone ? TextInputAction.done : TextInputAction.next,
      onChanged: (_) => setState(() {}),
      validator: phone ? (value) {
        final text = (value ?? '').trim();
        return text.isEmpty ? null : Validators.phone(text);
      } : null,
      style: const TextStyle(color: _navy, fontSize: 15, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Color(0xFF657377)),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        filled: true,
        fillColor: const Color(0xFFF4F8F9),
        prefixIcon: Padding(
          padding: const EdgeInsets.all(9),
          child: DecoratedBox(
            decoration: BoxDecoration(color: const Color(0xFFE4ECEF), borderRadius: BorderRadius.circular(9)),
            child: Icon(icon, color: _blue, size: 20),
          ),
        ),
        suffixIcon: const Icon(Icons.edit_outlined, size: 17, color: Color(0xFF8C9FA3)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: _border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: _border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: _blue, width: 1.8)),
      ),
    );
  }

  Widget _header() {
    return SizedBox(
      height: 153,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Positioned.fill(
            bottom: 35,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20), bottom: Radius.circular(18)),
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.bottomLeft, end: Alignment.topRight,
                      colors: [_navy, Color(0xFF326370), Color(0xFF4B7F89)]),
                ),
                child: Stack(children: [
                  const Positioned.fill(child: CustomPaint(painter: _ProfileHeaderShine())),
                  const Positioned(left: 16, top: 14, right: 48, child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Edit Profile', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                      SizedBox(height: 4),
                      Text('Personal account details', style: TextStyle(color: Color(0xFFE5EDEF), fontSize: 12)),
                    ],
                  )),
                  Positioned(right: 3, top: 3, child: IconButton(
                    tooltip: 'Close', color: Colors.white,
                    onPressed: _saving ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  )),
                ]),
              ),
            ),
          ),
          Positioned(bottom: 0, child: SizedBox(width: 82, height: 82, child: Stack(
            children: [
              Container(
                width: 78, height: 78,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white,
                    boxShadow: [BoxShadow(color: _navy.withValues(alpha: .25), blurRadius: 12, offset: const Offset(0, 5))]),
                child: Container(alignment: Alignment.center,
                  decoration: BoxDecoration(shape: BoxShape.circle,
                      gradient: const LinearGradient(colors: [Colors.white, Color(0xFFC9D9DD)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                      border: Border.all(color: _blue, width: 1.8)),
                  child: Text(_initials, style: const TextStyle(color: _navy, fontSize: 26, fontWeight: FontWeight.w800)),
                ),
              ),
              Positioned(right: 0, bottom: 2, child: Container(
                width: 27, height: 27,
                decoration: BoxDecoration(shape: BoxShape.circle, color: _blue, border: Border.all(color: Colors.white, width: 2)),
                child: const Icon(Icons.edit_outlined, color: Colors.white, size: 14),
              )),
            ],
          ))),
        ],
      ),
    );
  }

  Widget _saveButton() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF587F87), width: 2),
        boxShadow: [BoxShadow(color: _navy.withValues(alpha: .24), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF55828C), _blue, _navy]),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white, width: 1.2),
          ),
          child: InkWell(
            onTap: _saving ? null : _save,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 12),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (_saving)
                  const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                else
                  const Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Flexible(child: Text(_saving ? 'Saving...' : 'Save Changes',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15))),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: const BorderSide(color: _border, width: 1.5)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                _header(),
                const SizedBox(height: 7),
                Padding(padding: const EdgeInsets.symmetric(horizontal: 15), child: Text(_name,
                    textAlign: TextAlign.center, style: const TextStyle(color: _navy, fontSize: 19, fontWeight: FontWeight.w800))),
                const Text('Personal information', style: TextStyle(color: Color(0xFF78878B), fontSize: 12)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(15, 19, 15, 12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    _field('First name', Icons.person_outline_rounded, _first),
                    const SizedBox(height: 13),
                    _field('Last name', Icons.badge_outlined, _last),
                    const SizedBox(height: 13),
                    _field('Phone number', Icons.phone_outlined, _phone, phone: true),
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Text(_error!, style: const TextStyle(color: Color(0xFF875057))),
                    ],
                    const SizedBox(height: 19),
                    _saveButton(),
                    const SizedBox(height: 4),
                    TextButton(onPressed: _saving ? null : () => Navigator.of(context).pop(),
                        child: const Text('Cancel', style: TextStyle(color: _navy, fontWeight: FontWeight.w600))),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileHeaderShine extends CustomPainter {
  const _ProfileHeaderShine();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()..color = Colors.white.withValues(alpha: .10);
    final wave = Path()..moveTo(0, h * .72)
      ..quadraticBezierTo(w * .34, h * .42, w * .58, h * .83)
      ..quadraticBezierTo(w * .8, h * 1.05, w, h * .55)
      ..lineTo(w, h)..lineTo(0, h)..close();
    canvas.drawPath(wave, paint);
    paint..style = PaintingStyle.stroke..strokeWidth = 1.2;
    canvas.drawCircle(Offset(w * .94, 0), 62, paint);
    canvas.drawCircle(Offset(w * .94, 0), 85, paint);
  }

  @override
  bool shouldRepaint(covariant _ProfileHeaderShine oldDelegate) => false;
}

/// Dedicated Change Password dialog. Other profile forms are unchanged.
class _FloatingPasswordDialog extends StatefulWidget {
  const _FloatingPasswordDialog({required this.onSave});

  final Future<String> Function(Map<String, dynamic>) onSave;

  @override
  State<_FloatingPasswordDialog> createState() =>
      _FloatingPasswordDialogState();
}

class _FloatingPasswordDialogState extends State<_FloatingPasswordDialog> {
  static const _navy = Color(0xFF22414B);
  static const _blue = Color(0xFF326370);
  static const _border = Color(0xFFAFC0C4);
  final _formKey = GlobalKey<FormState>();
  final _old = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  final _hidden = <bool>[true, true, true];
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  int get _strength {
    final value = _new.text;
    if (value.isEmpty) return 0;
    if (Validators.password(value) != null) return 1;
    final variety = [
      RegExp(r'[a-z]').hasMatch(value),
      RegExp(r'[A-Z]').hasMatch(value),
      RegExp(r'[0-9]').hasMatch(value),
      RegExp(r'[^a-zA-Z0-9]').hasMatch(value),
    ].where((present) => present).length;
    if (value.length >= 12 && variety >= 3) return 4;
    if (value.length >= 10 && variety >= 2) return 3;
    return 2;
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final message = await widget.onSave(<String, dynamic>{
        'old_password': _old.text,
        'new_password': _new.text,
        'confirm_password': _confirm.text,
      });
      if (!mounted) return;
      setState(() => _saving = false);
      Navigator.of(context).pop(message);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not update password. Please try again.';
      });
    }
  }

  Widget _header() {
    return SizedBox(
      height: 157,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 118,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [_navy, _blue, Color(0xFF4B7F89)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: CustomPaint(
                painter: const _ProfileHeaderShine(),
                child: const Padding(
                  padding: EdgeInsets.fromLTRB(36, 17, 36, 37),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Change Password',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Protect your personal account',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFFE5EDEF),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            right: 3,
            top: 3,
            child: IconButton(
              tooltip: 'Close',
              onPressed: _saving ? null : () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded, color: Colors.white),
            ),
          ),
          Positioned(
            top: 78,
            child: Container(
              width: 78,
              height: 78,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x3522414B),
                    blurRadius: 13,
                    offset: Offset(0, 5),
                  ),
                ],
                border: Border.all(color: _border),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [Colors.white, Color(0xFFC9D9DD)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      border: Border.all(color: _blue, width: 1.5),
                    ),
                    child: const Center(
                      child: Icon(Icons.lock_rounded, color: _navy, size: 35),
                    ),
                  ),
                  Positioned(
                    bottom: -1,
                    right: -3,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: _blue,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(Icons.shield_outlined,
                          color: Colors.white, size: 15),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(
      int index,
      String label,
      TextEditingController controller,
      IconData icon,
      ) {
    return TextFormField(
      controller: controller,
      enabled: !_saving,
      obscureText: _hidden[index],
      autocorrect: false,
      enableSuggestions: false,
      keyboardType: TextInputType.visiblePassword,
      textInputAction: index == 2 ? TextInputAction.done : TextInputAction.next,
      onChanged: (_) => setState(() {}),
      validator: (raw) {
        final value = raw ?? '';
        if (value.isEmpty) return 'Required';
        if (index == 1) return Validators.password(value);
        if (index == 2 && value != _new.text) {
          return 'Passwords do not match';
        }
        return null;
      },
      style: const TextStyle(color: _navy, fontSize: 14),
      decoration: InputDecoration(
        labelText: '$label *',
        labelStyle: const TextStyle(color: Color(0xFF657377), fontSize: 12),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: 'Enter password',
        hintStyle: const TextStyle(color: Color(0xFF869497), fontSize: 13),
        filled: true,
        fillColor: const Color(0xFFF4F8F9),
        prefixIcon: Padding(
          padding: const EdgeInsets.all(8),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFFE4ECEF),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: _blue, size: 19),
          ),
        ),
        suffixIcon: IconButton(
          tooltip: _hidden[index] ? 'Show password' : 'Hide password',
          onPressed: _saving ? null : () {
            setState(() => _hidden[index] = !_hidden[index]);
          },
          icon: Icon(
            _hidden[index] ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            color: const Color(0xFF76888D),
            size: 19,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _blue, width: 1.5),
        ),
      ),
    );
  }

  Widget _strengthIndicator() {
    final level = _strength;
    const labels = ['Not entered', 'Weak', 'Fair', 'Good', 'Strong'];
    const colors = [
      Color(0xFFE2E8E9), Color(0xFF875057), Color(0xFF938265),
      Color(0xFF326370), Color(0xFF416764),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(child: Text('Password strength',
                style: TextStyle(color: Color(0xFF657377), fontSize: 11))),
            Text(labels[level], style: TextStyle(
                color: level == 0 ? const Color(0xFF78878B) : colors[level],
                fontWeight: FontWeight.w600, fontSize: 11)),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: List.generate(4, (i) => Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 4,
              margin: EdgeInsets.only(right: i == 3 ? 0 : 4),
              decoration: BoxDecoration(
                color: i < level ? colors[level] : colors[0],
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          )),
        ),
        const SizedBox(height: 5),
        const Text('Use at least 8 characters.',
            style: TextStyle(color: Color(0xFF657377), fontSize: 11)),
      ],
    );
  }

  Widget _saveButton() {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: _navy,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF587F87), width: 1.5),
        boxShadow: const [
          BoxShadow(color: Color(0x3522414B), blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF55828C), _blue, _navy],
            ),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: Colors.white, width: 1.2),
          ),
          child: InkWell(
            onTap: _saving ? null : _save,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_saving)
                    const SizedBox(width: 18, height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  else
                    const Icon(Icons.lock_outline_rounded, color: Colors.white, size: 19),
                  const SizedBox(width: 8),
                  Flexible(child: Text(
                    _saving ? 'Updating...' : 'Update Password',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white,
                        fontWeight: FontWeight.w700, fontSize: 14),
                  )),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: _border, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _header(),
                  const SizedBox(height: 7),
                  const Text('Secure Your Account', style: TextStyle(
                      color: _navy, fontWeight: FontWeight.w800, fontSize: 18)),
                  const Text('Update your login credentials', style: TextStyle(
                      color: Color(0xFF78878B), fontSize: 12)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(15, 18, 15, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _field(0, 'Current password', _old, Icons.lock_outline),
                        const SizedBox(height: 12),
                        _field(1, 'New password', _new, Icons.vpn_key_outlined),
                        const SizedBox(height: 12),
                        _field(2, 'Confirm new password', _confirm, Icons.verified_user_outlined),
                        const SizedBox(height: 12),
                        _strengthIndicator(),
                        if (_error != null) ...[
                          const SizedBox(height: 10),
                          Text(_error!, style: const TextStyle(color: Color(0xFF875057))),
                        ],
                        const SizedBox(height: 16),
                        _saveButton(),
                        TextButton(
                          onPressed: _saving ? null : () => Navigator.of(context).pop(),
                          child: const Text('Cancel', style: TextStyle(
                              color: _navy, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExecutiveProfileBanner extends StatelessWidget {
  const _ExecutiveProfileBanner({
    required this.user,
    required this.photo,
    required this.initials,
  });

  final UserModel user;
  final String? photo;
  final String initials;

  static const _navy = Color(0xFF22414B);
  static const _blue = Color(0xFF326370);
  static const _gold = Color(0xFFB7AA8E);

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(20);
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: const Color(0xFF587F87), width: 1.8),
        boxShadow: const [
          BoxShadow(color: Color(0x3322414B), blurRadius: 14, offset: Offset(0, 7)),
          BoxShadow(color: Color(0x18326370), blurRadius: 5, offset: Offset(0, 2)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            const Positioned.fill(
              child: CustomPaint(painter: _ExecutiveBannerPainter()),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final avatarArea = constraints.maxWidth * .40;
                  final avatarSize = (avatarArea - 14).clamp(54.0, 94.0).toDouble();
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: avatarArea,
                        child: Center(
                          child: Container(
                            width: avatarSize,
                            height: avatarSize,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [Color(0xFFE7DFC9), _gold, Color(0xFF887658)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: const [
                                BoxShadow(color: Color(0x66192E35), blurRadius: 10, offset: Offset(0, 5)),
                              ],
                            ),
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 1.8),
                                gradient: const LinearGradient(
                                  colors: [Colors.white, Color(0xFFC9D9DD)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                              child: ClipOval(
                                child: photo != null && photo!.isNotEmpty
                                    ? ProfilePhoto(path: photo, radius: avatarSize / 2)
                                    : Center(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(initials, style: const TextStyle(
                                      color: _navy, fontSize: 35, fontWeight: FontWeight.w800,
                                    )),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: const Color(0xFFAFC2C7)),
                              ),
                              child: const Text('ACCOUNT PROFILE', style: TextStyle(
                                color: _blue, fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: .3,
                              )),
                            ),
                            const SizedBox(height: 8),
                            Text(user.displayName, style: const TextStyle(
                              color: _navy, fontSize: 23, fontWeight: FontWeight.w800, height: 1.12,
                            )),
                            const SizedBox(height: 6),
                            Container(width: 36, height: 3, decoration: BoxDecoration(
                              color: _gold, borderRadius: BorderRadius.circular(3),
                            )),
                            const SizedBox(height: 8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.mail_outline_rounded, color: _blue, size: 14),
                                const SizedBox(width: 4),
                                Expanded(child: Text(user.email, style: const TextStyle(
                                  color: Color(0xFF556569), fontSize: 11, height: 1.3,
                                ))),
                              ],
                            ),
                            const SizedBox(height: 9),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                              decoration: BoxDecoration(
                                color: _navy,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: const Color(0xFF587F87)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.shield_outlined, color: _gold, size: 15),
                                  const SizedBox(width: 5),
                                  Flexible(child: Text(Fmt.label(user.role), style: const TextStyle(
                                    color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600,
                                  ))),
                                ],
                              ),
                            ),
                            if (user.isVerified) ...[
                              const SizedBox(height: 5),
                              const Row(children: [
                                Icon(Icons.verified, color: _blue, size: 13),
                                SizedBox(width: 4),
                                Flexible(child: Text('Email verified', style: TextStyle(color: _navy, fontSize: 10))),
                              ]),
                            ],
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  margin: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: Colors.white, width: 1.3),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExecutiveBannerPainter extends CustomPainter {
  const _ExecutiveBannerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = const LinearGradient(
      colors: [Colors.white, Color(0xFFC9D9DD)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ).createShader(rect));
    final w = size.width;
    final h = size.height;
    final curve = Path()
      ..moveTo(w * .36, 0)
      ..quadraticBezierTo(w * .46, h * .50, w * .34, h);
    final panel = Path.from(curve)..lineTo(0, h)..lineTo(0, 0)..close();
    canvas.drawPath(panel, Paint()..shader = const LinearGradient(
      colors: [Color(0xFF487B86), Color(0xFF192E35)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ).createShader(rect));
    canvas.save();
    canvas.clipPath(panel);
    canvas.drawCircle(Offset(w * .20, h * .53), h * .43, Paint()
      ..color = const Color(0x33FFFFFF)..style = PaintingStyle.stroke..strokeWidth = 1);
    final wave = Path()..moveTo(0, h * .90)
      ..quadraticBezierTo(w * .20, h * .60, w * .45, h * .85)
      ..lineTo(w * .45, h)..lineTo(0, h)..close();
    canvas.drawPath(wave, Paint()..color = const Color(0x3395B2B8));
    final shine = Path()..moveTo(w * .08, 0)..lineTo(w * .17, 0)
      ..lineTo(0, h * .78)..lineTo(0, h * .40)..close();
    canvas.drawPath(shine, Paint()..color = const Color(0x22FFFFFF));
    canvas.restore();
    canvas.drawPath(curve, Paint()
      ..shader = const LinearGradient(colors: [Color(0xFFE7DFC9), Color(0xFFB7AA8E), Color(0xFF887658)],
          begin: Alignment.topCenter, end: Alignment.bottomCenter).createShader(rect)
      ..style = PaintingStyle.stroke..strokeWidth = 3.5);
  }

  @override
  bool shouldRepaint(covariant _ExecutiveBannerPainter oldDelegate) => false;
}
