import 'package:flutter/material.dart' hide Text;

import '../../../l10n/tr_text.dart';
import '../../../utils/helpers.dart';

import '../../../api/api_exception.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/validators.dart';
import '../../../widgets/simple/simple_design.dart' show IconTile, SimpleCard;
import '../../shared/context_ext.dart';

/// Caretaker admin adds a caretaker:
/// 1. email -> Send OTP, 2. OTP -> Verify, 3. details form -> Create.
/// The employee code is given automatically.
class RegisterCaretakerScreen extends StatefulWidget {
  const RegisterCaretakerScreen({super.key});

  /// Opens the screen; true when a caretaker was created.
  static Future<bool> open(BuildContext context) async =>
      await Navigator.push<bool>(
        context,
        MaterialPageRoute<bool>(builder: (_) => const RegisterCaretakerScreen()),
      ) ??
      false;

  @override
  State<RegisterCaretakerScreen> createState() =>
      _RegisterCaretakerScreenState();
}

class _RegisterCaretakerScreenState extends State<RegisterCaretakerScreen> {
  int _step = 0;
  bool _busy = false;
  String? _error;
  String _employeeCode = '';
  bool _showPassword = false;

  final _email = TextEditingController();
  final _otp = TextEditingController();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _experience = TextEditingController();
  final _address = TextEditingController();
  final _dob = TextEditingController();
  final _aadhaar = TextEditingController();
  String? _gender;
  bool? _addicted;
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    for (final c in [
      _email, _otp, _first, _last, _phone, _password, _experience, _address,
      _dob, _aadhaar,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String get _mail => _email.text.trim().toLowerCase();

  Future<void> _run(Future<void> Function() action) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Something went wrong. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String text) => ScaffoldMessenger.maybeOf(context)
      ?.showSnackBar(SnackBar(content: Text(text)));

  Future<void> _sendOtp() async {
    if (Validators.email(_mail) != null || _mail.isEmpty) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    await _run(() async {
      final msg = await context.services.team.sendRegistrationOtp(_mail);
      if (!mounted) return;
      _snack(msg);
      setState(() => _step = 1);
    });
  }

  Future<void> _verify() async {
    final otp = _otp.text.trim();
    if (otp.length != 6) {
      setState(() => _error = 'Enter the 6 digit OTP.');
      return;
    }
    await _run(() async {
      final code =
          await context.services.team.verifyRegistrationOtp(_mail, otp);
      if (!mounted) return;
      setState(() {
        _employeeCode = code;
        _step = 2;
      });
    });
  }

  Future<void> _create() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await _run(() async {
      final msg = await context.services.team.registerCaretaker({
        'email': _mail,
        'otp': _otp.text.trim(),
        'first_name': _first.text,
        'last_name': _last.text,
        'phone': _phone.text,
        'password': _password.text,
        'experience_years': _experience.text,
        'address': _address.text,
        'date_of_birth': _dob.text,
        'gender': ?_gender,
        'aadhaar_number': _aadhaar.text.replaceAll(' ', ''),
        'is_addicted': ?_addicted,
      });
      if (!mounted) return;
      _snack(msg);
      Navigator.pop(context, true);
    });
  }

  Widget _steps() {
    const labels = ['Email', 'Verify OTP', 'Details'];
    final t = Theme.of(context).textTheme;
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.only(bottom: 18),
                color: i <= _step ? AppColors.primary : AppColors.border,
              ),
            ),
          Column(
            children: [
              CircleAvatar(
                radius: 15,
                backgroundColor:
                    i <= _step ? AppColors.primary : AppColors.tonal,
                foregroundColor:
                    i <= _step ? Colors.white : AppColors.primaryDark,
                child: i < _step
                    ? const Icon(Icons.check_rounded, size: 16)
                    : Text('${i + 1}',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 4),
              Text(labels[i], style: t.labelSmall),
            ],
          ),
        ],
      ],
    );
  }

  Widget _title(IconData icon, String title, String text) {
    final t = Theme.of(context).textTheme;
    return Row(
      children: [
        IconTile(icon),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: t.titleMedium),
              Text(text, style: t.bodySmall),
            ],
          ),
        ),
      ],
    );
  }

  Widget _emailStep() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _title(Icons.alternate_email_rounded, 'Caretaker email',
              'An OTP will be sent to this email.'),
          const SizedBox(height: 16),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: tr('Email'),
              prefixIcon: Icon(Icons.mail_outline_rounded),
            ),
            onSubmitted: (_) => _sendOtp(),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy ? null : _sendOtp,
            icon: const Icon(Icons.send_rounded),
            label: const Text('Send OTP'),
          ),
        ],
      );

  Widget _otpStep() {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(Icons.mark_email_read_outlined, 'Enter OTP',
            'Ask the caretaker for the 6 digit OTP sent to $_mail.'),
        const SizedBox(height: 16),
        TextField(
          controller: _otp,
          keyboardType: TextInputType.number,
          maxLength: 6,
          textAlign: TextAlign.center,
          style: t.headlineSmall?.copyWith(letterSpacing: 8),
          decoration: const InputDecoration(counterText: '', hintText: '------'),
          onSubmitted: (_) => _verify(),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _busy ? null : _verify,
          icon: const Icon(Icons.verified_outlined),
          label: const Text('Verify OTP'),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: _busy ? null : () => setState(() => _step = 0),
              child: const Text('Change email'),
            ),
            TextButton(
              onPressed: _busy ? null : _sendOtp,
              child: const Text('Resend OTP'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _detailsStep() {
    final t = Theme.of(context).textTheme;
    InputDecoration deco(String label, IconData icon, {String? helper}) =>
        InputDecoration(
            labelText: tr(label), prefixIcon: Icon(icon), helperText: tr(helper));
    String? required(String? v) =>
        (v ?? '').trim().isEmpty ? 'Required' : null;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _title(Icons.badge_outlined, 'Caretaker details',
              'Email verified: $_mail'),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.tonal,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.confirmation_number_outlined,
                    color: AppColors.primaryDark),
                const SizedBox(width: 10),
                Text('Employee code', style: t.bodySmall),
                const Spacer(),
                Text(_employeeCode.isEmpty ? 'Automatic' : _employeeCode,
                    style: t.titleMedium?.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _first,
            textCapitalization: TextCapitalization.words,
            decoration: deco('First name', Icons.person_outline),
            validator: trValidator(required),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _last,
            textCapitalization: TextCapitalization.words,
            decoration: deco('Last name', Icons.person_outline),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            maxLength: 10,
            decoration: deco('Mobile number', Icons.phone_outlined)
                .copyWith(counterText: ''),
            validator: trValidator((v) => required(v) ?? Validators.phone(v!.trim())),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _password,
            obscureText: !_showPassword,
            decoration: deco('Login password', Icons.lock_outline,
                    helper: 'At least 8 characters. Share it with the caretaker.')
                .copyWith(
              suffixIcon: IconButton(
                icon: Icon(_showPassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined),
                onPressed: () =>
                    setState(() => _showPassword = !_showPassword),
              ),
            ),
            validator: trValidator((v) => (v ?? '').length < 8
                ? 'Password must be at least 8 characters.'
                : null),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _dob,
            readOnly: true,
            decoration: deco('Date of birth', Icons.cake_outlined,
                helper: 'Age limit: 18 to 45 years.'),
            validator: trValidator((v) =>
                required(v) ?? Validators.caretakerDob(v!.trim())),
            onTap: () async {
              final now = DateTime.now();
              final picked = await showDatePicker(
                context: context,
                initialDate: DateTime(now.year - 30, now.month, now.day),
                firstDate: DateTime(now.year - 70),
                lastDate: now,
              );
              if (picked != null) _dob.text = Fmt.apiDate(picked);
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _gender,
            decoration: deco('Gender', Icons.wc_outlined),
            items: const [
              DropdownMenuItem(value: 'FEMALE', child: Text('Female')),
              DropdownMenuItem(value: 'MALE', child: Text('Male')),
              DropdownMenuItem(value: 'OTHER', child: Text('Other')),
            ],
            onChanged: (v) => setState(() => _gender = v),
            validator: trValidator((v) => v == null ? 'Required' : null),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _aadhaar,
            keyboardType: TextInputType.number,
            maxLength: 12,
            decoration: deco('Aadhaar card number', Icons.credit_card_outlined)
                .copyWith(counterText: ''),
            validator: trValidator((v) => required(v) ?? Validators.aadhaar(v!.trim())),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<bool>(
            initialValue: _addicted,
            decoration: deco('Addict / non addict', Icons.smoke_free_outlined),
            items: const [
              DropdownMenuItem(value: false, child: Text('Non addict')),
              DropdownMenuItem(
                  value: true, child: Text('Addict (alcohol / tobacco / drugs)')),
            ],
            onChanged: (v) => setState(() => _addicted = v),
            validator: trValidator((v) => v == null ? 'Required' : null),
          ),
          const SizedBox(height: 12),
          Text(
              'The caretaker uploads the non-criminal certificate from '
              'Profile > Non-criminal certificate after logging in.',
              style: t.bodySmall),
          const SizedBox(height: 12),
          TextFormField(
            controller: _experience,
            keyboardType: TextInputType.number,
            decoration: deco('Experience (years)', Icons.work_outline),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _address,
            maxLines: 2,
            decoration: deco('Address', Icons.home_outlined),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _busy ? null : _create,
            icon: const Icon(Icons.person_add_alt_1_outlined),
            label: const Text('Create caretaker'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Add caretaker')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _steps(),
            const SizedBox(height: 16),
            if (_busy) const LinearProgressIndicator(),
            if (_error != null)
              Container(
                margin: const EdgeInsets.only(bottom: 12, top: 4),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.dangerBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(_error!,
                    style: const TextStyle(color: AppColors.danger)),
              ),
            SimpleCard(
              child: switch (_step) {
                0 => _emailStep(),
                1 => _otpStep(),
                _ => _detailsStep(),
              },
            ),
          ],
        ),
      ),
    );
  }
}
