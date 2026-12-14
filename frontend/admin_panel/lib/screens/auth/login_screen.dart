import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../config/app_config.dart';
import '../../utils/app_colors.dart';
import '../../utils/validators.dart';
import '../../widgets/buttons/primary_button.dart';
import '../../widgets/common/app_scope.dart';
import '../../widgets/text_fields/app_text_field.dart';
import 'auth_layout.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.allowRegistration = false});

  final bool allowRegistration;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_busy || !_form.currentState!.validate()) return;
    final session = AppScope.of(context).session;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await session.login(_email.text.trim(), _password.text);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not sign in.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _push(Widget screen) {
    Navigator.push(
        context, MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final message = _error ?? AppScope.of(context).session.notice;
    return AuthLayout(
      title: 'Sign in',
      subtitle: 'Enter your super admin account details',
      children: [
        Form(
          key: _form,
          child: Column(
            children: [
              AppTextField(
                controller: _email,
                label: 'Email',
                icon: Icons.mail_outline,
                keyboardType: TextInputType.emailAddress,
                validator: (v) => Validators.email((v ?? '').trim()),
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _password,
                label: 'Password',
                icon: Icons.lock_outline,
                password: true,
                validator: (v) =>
                    (v ?? '').isEmpty ? 'Enter your password' : null,
                onSubmitted: (_) => _login(),
              ),
            ],
          ),
        ),
        if (message != null) ...[
          const SizedBox(height: 12),
          Text(message, style: const TextStyle(color: AppColors.danger)),
        ],
        const SizedBox(height: 18),
        PrimaryButton(label: 'Sign in', busy: _busy, onPressed: _login),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => _push(const ForgotPasswordScreen()),
          child: const Text('Forgot password?'),
        ),
        if (widget.allowRegistration)
          TextButton(
            onPressed: () => _push(const RegisterScreen()),
            child: const Text('New customer? Create an account'),
          ),
        const SizedBox(height: 8),
        const Text(
          'Server: ${AppConfig.baseUrl}',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
      ],
    );
  }
}
