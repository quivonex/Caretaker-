import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import '../common/app_scope.dart';
import '../common/design_variant.dart';

/// Asks for confirmation and signs out.
Future<void> confirmLogout(
  BuildContext context, {
  bool profileStyle = false,
}) async {
  final session = AppScope.of(context).session;
  final useProfileDialog = profileStyle || useCaretakerDesign(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialog) => useProfileDialog
        ? const _CaretakerLogoutDialog()
        : AlertDialog(
            title: const Text('Log out?'),
            content: const Text(
              'Are you sure you want to log out of Caretaker?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.danger,
                ),
                onPressed: () => Navigator.pop(dialog, true),
                child: const Text('Log out'),
              ),
            ],
          ),
  );
  if (ok == true) await session.logout();
}

class _CaretakerLogoutDialog extends StatelessWidget {
  const _CaretakerLogoutDialog();

  static const _red = Color(0xFF894F58);
  static const _buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(14)),
  );

  @override
  Widget build(BuildContext context) {
    final cancel = OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primaryDark,
        backgroundColor: const Color(0xFFF7F4F9),
        side: const BorderSide(color: Color(0xFFA592B9)),
        minimumSize: const Size.fromHeight(44),
        shape: _buttonShape,
      ),
      onPressed: () => Navigator.of(context).pop(false),
      child: const Text('Cancel'),
    );
    final confirm = FilledButton.icon(
      style: FilledButton.styleFrom(
        foregroundColor: Colors.white,
        backgroundColor: _red,
        minimumSize: const Size.fromHeight(44),
        shape: _buttonShape,
      ),
      onPressed: () => Navigator.of(context).pop(true),
      icon: const Icon(Icons.logout_rounded, size: 18),
      label: const Text('Log out'),
    );

    return Dialog(
      backgroundColor: const Color(0xFFFAF9FA),
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: const BorderSide(color: AppColors.tonalBorder),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: () => Navigator.of(context).pop(false),
                  icon: const Icon(Icons.close, size: 19),
                  color: AppColors.textMuted,
                ),
              ),
              const Center(
                child: CircleAvatar(
                  radius: 31,
                  backgroundColor: Color(0xFFF2EAEE),
                  child: Icon(Icons.logout_rounded, color: _red, size: 32),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Log Out?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'Are you sure you want to log out of Caretaker ERP?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth < 235 ||
                      MediaQuery.textScalerOf(context).scale(14) > 18) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [cancel, const SizedBox(height: 8), confirm],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: cancel),
                      const SizedBox(width: 8),
                      Expanded(child: confirm),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
