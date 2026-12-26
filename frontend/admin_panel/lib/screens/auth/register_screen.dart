import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../models/request/auth_requests.dart';
import '../../utils/app_colors.dart';
import '../../utils/validators.dart';
import '../../widgets/buttons/primary_button.dart';
import '../../widgets/common/app_scope.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/text_fields/app_text_field.dart';
import 'auth_layout.dart';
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
    const gap = SizedBox(height: 12);
    return AuthLayout(
      title: 'Create account',
      subtitle: 'Register as a customer',
      showBack: true,
      children: [
        Form(
          key: _form,
          child: Column(
            children: [
              AppTextField(
                  controller: _first,
                  label: 'First name',
                  errorText: _errors['first_name']),
              gap,
              AppTextField(
                  controller: _last,
                  label: 'Last name',
                  errorText: _errors['last_name']),
              gap,
              AppTextField(
                controller: _email,
                label: 'Email *',
                keyboardType: TextInputType.emailAddress,
                errorText: _errors['email'],
                validator: (v) => Validators.email((v ?? '').trim()),
              ),
              gap,
              AppTextField(
                controller: _phone,
                label: 'Phone',
                keyboardType: TextInputType.phone,
                errorText: _errors['phone'],
                validator: (v) => (v ?? '').trim().isEmpty
                    ? null
                    : Validators.phone(v!.trim()),
              ),
              gap,
              AppTextField(
                controller: _password,
                label: 'Password *',
                password: true,
                errorText: _errors['password'],
                validator: (v) => Validators.password(v ?? ''),
              ),
              gap,
              AppTextField(
                controller: _confirm,
                label: 'Confirm password *',
                password: true,
                errorText: _errors['confirm_password'],
                validator: (v) =>
                    v == _password.text ? null : 'Passwords do not match',
              ),
            ],
          ),
        ),
        if (_error != null) ...[
          gap,
          Text(_error!, style: const TextStyle(color: AppColors.danger)),
        ],
        const SizedBox(height: 18),
        PrimaryButton(label: 'Register', busy: _busy, onPressed: _register),
      ],
    );
  }
}
