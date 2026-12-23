import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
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

  /// Two steps: e-mail -> OTP mailed -> enter OTP.
  Future<void> _otpLogin() async {
    final session = AppScope.of(context).session;
    final messenger = ScaffoldMessenger.of(context);
    final emailCtrl = TextEditingController(text: _email.text.trim());
    final otpCtrl = TextEditingController();
    var sent = false;
    String? error;
    await showDialog<void>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (dialog, setLocal) {
          Future<void> next() async {
            setLocal(() => error = null);
            try {
              if (!sent) {
                await session.services.auth.sendLoginOtp(emailCtrl.text.trim());
                setLocal(() => sent = true);
              } else {
                await session.loginWithOtp(emailCtrl.text.trim(), otpCtrl.text.trim());
                if (dialog.mounted) Navigator.pop(dialog);
              }
            } on ApiException catch (e) {
              setLocal(() => error = e.message);
            } catch (_) {
              setLocal(() => error = 'Something went wrong. Please try again.');
            }
          }

          return AlertDialog(
            title: const Text('Login with OTP'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: emailCtrl,
                  enabled: !sent,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(labelText: tr('Email')),
                ),
                if (sent) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: otpCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: InputDecoration(
                        labelText: tr('OTP from your email')),
                  ),
                ],
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(error!,
                        style: const TextStyle(color: AppColors.danger)),
                  ),
              ],
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialog),
                  child: const Text('Cancel')),
              FilledButton(
                  onPressed: next,
                  child: Text(sent ? 'Verify & login' : 'Send OTP')),
            ],
          );
        },
      ),
    );
    emailCtrl.dispose();
    otpCtrl.dispose();
    if (!mounted) return;
    messenger.hideCurrentSnackBar();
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
      title: 'Welcome Back!',
      subtitle: 'Login to continue',
      cardTitle: 'Account Login',
      cardSubtitle: 'Enter your account credentials',
      children: [
        Form(
          key: _form,
          child: Column(
            children: [
              AppTextField(
                controller: _email,
                label: 'Email Address',
                showLabel: false,
                icon: Icons.mail_outline,
                keyboardType: TextInputType.emailAddress,
                validator: (v) => Validators.email((v ?? '').trim()),
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _password,
                label: 'Password',
                showLabel: false,
                icon: Icons.lock_outline,
                password: true,
                validator: (v) =>
                    (v ?? '').isEmpty ? 'Enter your password' : null,
                onSubmitted: (_) => _login(),
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => _push(const ForgotPasswordScreen()),
            child: const Text('Forgot Password?'),
          ),
        ),
        if (message != null) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.dangerBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: AppColors.danger.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline_rounded,
                    size: 19, color: AppColors.danger),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(message,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.danger)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 9),
        PrimaryButton(label: 'Login', busy: _busy, onPressed: _login),
        const SizedBox(height: 16),
        const Row(
          children: [
            Expanded(child: Divider()),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text('OR',
                  style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ),
            Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _busy ? null : _otpLogin,
          icon: const Icon(Icons.mark_email_read_outlined, size: 18),
          label: const Text('Login with OTP on email'),
        ),
      ],
      footer: [
        if (widget.allowRegistration) ...[
          const SizedBox(height: 18),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text("Don't have an account?",
                  style: TextStyle(color: AppColors.textMuted)),
              TextButton(
                onPressed: () => _push(const RegisterScreen()),
                style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact),
                child: const Text('Register',
                    style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
      /*  const Text(
          'Server: ${AppConfig.baseUrl}',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),*/
      ],
    );
  }
}
