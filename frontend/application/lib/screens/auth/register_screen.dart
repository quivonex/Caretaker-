import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../models/request/auth_requests.dart';
import '../../utils/app_colors.dart';
import '../../utils/validators.dart';
import '../../widgets/buttons/primary_button.dart';
import '../../widgets/common/app_scope.dart';
import '../../widgets/common/brand_mark.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/text_fields/app_text_field.dart';
import 'otp_verification_screen.dart';

/// Customer self registration.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  Map<String, String> _errors = {};
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_first, _last, _email, _phone, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _optional(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _register() async {
    setState(() {
      _errors = {};
      _error = null;
    });
    if (!_form.currentState!.validate()) return;
    final auth = AppScope.of(context).services.auth;
    setState(() => _busy = true);
    try {
      final email = _email.text.trim();
      final message = await auth.register(RegisterRequest(
        email: email,
        password: _password.text,
        confirmPassword: _confirm.text,
        firstName: _optional(_first),
        lastName: _optional(_last),
        phone: _optional(_phone),
      ));
      if (!mounted) return;
      showMessage(context, message);
      final verify = await confirm(context,
          title: 'Verify email',
          message: 'Do you want to verify your email with a code now?',
          confirmLabel: 'Send code');
      if (verify && mounted) {
        final sent = await runAction(
            context,
            () => auth.sendOtp(SendOtpRequest(
                email: email, purpose: 'EMAIL_VERIFICATION')));
        if (sent && mounted) {
          await Navigator.push(
            context,
            MaterialPageRoute<String>(
              builder: (_) => OtpVerificationScreen(
                  email: email, purpose: 'EMAIL_VERIFICATION'),
            ),
          );
        }
      }
      if (mounted) Navigator.pop(context);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _errors = error.fieldErrors;
        _error = error.message;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 14);
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        leading: IconButton(
          tooltip: tr('Back'),
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Text('Create account'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: BrandBadge()),
                    const SizedBox(height: 20),
                    Text('Join Caretaker',
                        textAlign: TextAlign.center,
                        style: textTheme.displayMedium),
                    const SizedBox(height: 6),
                    Text(
                      'Create your customer account to book care.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyLarge
                          ?.copyWith(color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 26),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: AppTextField(
                              controller: _first,
                              label: 'First name',
                              showLabel: false,
                              errorText: _errors['first_name']),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AppTextField(
                              controller: _last,
                              label: 'Last name',
                              showLabel: false,
                              errorText: _errors['last_name']),
                        ),
                      ],
                    ),
                    gap,
                    AppTextField(
                      controller: _email,
                      label: 'Email address *',
                      showLabel: false,
                      keyboardType: TextInputType.emailAddress,
                      errorText: _errors['email'],
                      validator: (v) => Validators.email((v ?? '').trim()),
                    ),
                    gap,
                    AppTextField(
                      controller: _phone,
                      label: 'Mobile phone (optional)',
                      showLabel: false,
                      keyboardType: TextInputType.phone,
                      errorText: _errors['phone'],
                      validator: (v) => (v ?? '').trim().isEmpty
                          ? null
                          : Validators.phone(v!.trim()),
                    ),
                    gap,
                    AppTextField(
                      controller: _password,
                      label: 'Create password *',
                      showLabel: false,
                      password: true,
                      errorText: _errors['password'],
                      validator: (v) => Validators.newPassword(v ?? ''),
                    ),
                    gap,
                    AppTextField(
                      controller: _confirm,
                      label: 'Confirm password *',
                      showLabel: false,
                      password: true,
                      errorText: _errors['confirm_password'],
                      validator: (v) => v == _password.text
                          ? null
                          : 'Passwords do not match',
                    ),
                    if (_error != null) ...[
                      gap,
                      Text(_error!,
                          style: const TextStyle(color: AppColors.danger)),
                    ],
                    const SizedBox(height: 22),
                    PrimaryButton(
                        label: 'Create account',
                        busy: _busy,
                        onPressed: _register),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
