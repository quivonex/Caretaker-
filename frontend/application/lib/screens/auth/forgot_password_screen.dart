import 'package:flutter/material.dart';

import '../../models/request/auth_requests.dart';
import '../../utils/validators.dart';
import '../../widgets/buttons/primary_button.dart';
import '../../widgets/common/app_scope.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/text_fields/app_text_field.dart';
import 'auth_layout.dart';
import 'otp_verification_screen.dart';

/// Email -> OTP -> new password.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  static const String _purpose = 'PASSWORD_RESET';

  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  /// Given by the backend after the OTP was entered.
  String? _resetToken;

  bool get _verified => _resetToken != null;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    if (!_form.currentState!.validate()) return;
    final auth = AppScope.of(context).services.auth;
    final email = _email.text.trim();
    final sent = await runAction(context,
        () => auth.sendOtp(SendOtpRequest(email: email, purpose: _purpose)));
    if (!sent || !mounted) return;
    final resetToken = await Navigator.push<String>(
      context,
      MaterialPageRoute<String>(
        builder: (_) =>
            OtpVerificationScreen(email: email, purpose: _purpose),
      ),
    );
    if (resetToken != null && mounted) setState(() => _resetToken = resetToken);
  }

  Future<void> _reset() async {
    if (!_form.currentState!.validate()) return;
    final auth = AppScope.of(context).services.auth;
    final ok = await runAction(
        context,
        () => auth.resetPassword(ResetPasswordRequest(
              email: _email.text.trim(),
              newPassword: _password.text,
              confirmPassword: _confirm.text,
              resetToken: _resetToken ?? '',
            )));
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      title: 'Reset password',
      cardTitle: 'Account Recovery',
      cardIcon: Icons.key_rounded,
      subtitle: _verified
          ? 'Choose a new password'
          : 'We will send a code for your email',
      showBack: true,
      children: [
        Form(
          key: _form,
          child: Column(
            children: [
              if (!_verified)
                AppTextField(
                  controller: _email,
                  label: 'Email',
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) => Validators.email((v ?? '').trim()),
                )
              else ...[
                AppTextField(
                  controller: _password,
                  label: 'New password',
                  password: true,
                  validator: (v) => Validators.newPassword(v ?? ''),
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _confirm,
                  label: 'Confirm password',
                  password: true,
                  validator: (v) =>
                      v == _password.text ? null : 'Passwords do not match',
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        PrimaryButton(
          label: _verified ? 'Save password' : 'Send code',
          onPressed: _verified ? _reset : _sendCode,
        ),
      ],
    );
  }
}
