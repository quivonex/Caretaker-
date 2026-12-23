import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../models/request/auth_requests.dart';
import '../../widgets/buttons/primary_button.dart';
import '../../widgets/common/app_scope.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/text_fields/app_text_field.dart';
import 'auth_layout.dart';

/// Verifies an OTP. Pops with true on success.
class OtpVerificationScreen extends StatefulWidget {
  const OtpVerificationScreen(
      {super.key, required this.email, required this.purpose});

  final String email;

  /// `EMAIL_VERIFICATION` or `PASSWORD_RESET`.
  final String purpose;

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final _otp = TextEditingController();

  @override
  void dispose() {
    _otp.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_otp.text.trim().isEmpty) {
      showMessage(context, 'Enter the code', error: true);
      return;
    }
    final auth = AppScope.of(context).services.auth;
    final ok = await runAction(
        context,
        () => auth.verifyOtp(VerifyOtpRequest(
            email: widget.email,
            otp: _otp.text.trim(),
            purpose: widget.purpose)));
    if (ok && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final auth = AppScope.of(context).services.auth;
    return AuthLayout(
      title: 'Enter code',
      cardTitle: 'Verification',
      cardIcon: Icons.mark_email_read_outlined,
      subtitle: 'A one time code was sent for ${widget.email}',
      showBack: true,
      children: [
        AppTextField(
          controller: _otp,
          label: 'OTP',
          keyboardType: TextInputType.number,
          onSubmitted: (_) => _verify(),
        ),
        const SizedBox(height: 18),
        PrimaryButton(label: 'Verify', onPressed: _verify),
        TextButton(
          onPressed: () => runAction(
              context,
              () => auth.sendOtp(SendOtpRequest(
                  email: widget.email, purpose: widget.purpose))),
          child: const Text('Send a new code'),
        ),
      ],
    );
  }
}
