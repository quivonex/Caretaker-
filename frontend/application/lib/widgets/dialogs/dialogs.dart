import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../utils/app_colors.dart';

void showSnack(ScaffoldMessengerState messenger, String message,
    {bool error = false}) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: error ? AppColors.danger : AppColors.primaryDark,
      duration: Duration(seconds: error ? 6 : 3),
    ));
}

void showMessage(BuildContext context, String message, {bool error = false}) =>
    showSnack(ScaffoldMessenger.of(context), message, error: error);

Future<bool> confirm(
    BuildContext context, {
      required String title,
      required String message,
      String confirmLabel = 'Confirm',
      bool danger = false,
    }) async {
  final notificationDelete = danger &&
      title.trim().toLowerCase() == 'delete all' &&
      message.toLowerCase().contains('notifications');
  final result = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: !notificationDelete,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: notificationDelete ? Colors.transparent : null,
    builder: (sheet) => notificationDelete
        ? const _DeleteNotificationsSheet()
        : SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 22),
            FilledButton(
              style: danger ? FilledButton.styleFrom(backgroundColor: AppColors.danger) : null,
              onPressed: () => Navigator.pop(sheet, true),
              child: Text(confirmLabel),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.pop(sheet, false),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    ),
  );
  return result ?? false;
}

class _DeleteNotificationsSheet extends StatelessWidget {
  const _DeleteNotificationsSheet();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Colors.white, Color(0xFFE6EEED)]),
        ),
        child: Stack(
          children: [
            const Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _DeleteWavePainter()))),
            SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(child: Container(width: 40, height: 5,
                        decoration: BoxDecoration(color: const Color(0xFF719F99), borderRadius: BorderRadius.circular(10)))),
                    const SizedBox(height: 18),
                    const Center(child: _DeleteIllustration()),
                    const SizedBox(height: 16),
                    const Text('Delete All Notifications?', textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.text, fontSize: 21, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 10),
                    const Text('This will remove all your notifications. Do you want to continue?',
                        textAlign: TextAlign.center, style: TextStyle(color: AppColors.textMuted, fontSize: 14, height: 1.5)),
                    const SizedBox(height: 24),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                            colors: [Color(0xFFBE8281), Color(0xFF95595F)]),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: const [BoxShadow(color: Color(0x26A06262), blurRadius: 12, offset: Offset(0, 5))],
                      ),
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: Colors.transparent, foregroundColor: Colors.white,
                            minimumSize: const Size(0, 50), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                        onPressed: () => Navigator.pop(context, true),
                        icon: const Icon(Icons.delete_outline_rounded, size: 22),
                        label: const Text('Delete All', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.primaryDark,
                          minimumSize: const Size(0, 50), side: const BorderSide(color: AppColors.primary, width: 1.3),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeleteIllustration extends StatelessWidget {
  const _DeleteIllustration();

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/delete_notifications.png',
      width: 150,
      height: 132,
      fit: BoxFit.contain,
    );
  }
}

class _DeleteWavePainter extends CustomPainter {
  const _DeleteWavePainter();
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(0, size.height - 36)
      ..quadraticBezierTo(size.width * .2, size.height - 65, size.width * .45, size.height - 18)
      ..quadraticBezierTo(size.width * .7, size.height + 8, size.width, size.height - 38)
      ..lineTo(size.width, size.height)..lineTo(0, size.height)..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFB1CDC9).withValues(alpha: .45));
  }
  @override
  bool shouldRepaint(covariant _DeleteWavePainter oldDelegate) => false;
}

/// Runs a backend action with a progress overlay and shows the outcome.
Future<bool> runAction(BuildContext context, Future<String> Function() action) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final messenger = ScaffoldMessenger.of(context);
  final progress = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(canPop: false, child: Center(child: CircularProgressIndicator())),
  );
  navigator.push(progress);
  try {
    final message = await action();
    showSnack(messenger, message);
    return true;
  } on ApiException catch (error) {
    showSnack(messenger, error.message, error: true);
    return false;
  } catch (_) {
    showSnack(messenger, 'Something went wrong.', error: true);
    return false;
  } finally {
    if (progress.isActive) navigator.removeRoute(progress);
  }
}

/// Confirmation followed by [runAction].
Future<bool> confirmAndRun(BuildContext context, {
  required String title,
  required String message,
  required Future<String> Function() action,
  bool danger = false,
}) async {
  final ok = await confirm(context, title: title, message: message, confirmLabel: title, danger: danger);
  if (!ok || !context.mounted) return false;
  return runAction(context, action);
}
