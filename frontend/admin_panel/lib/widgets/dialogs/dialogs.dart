import 'package:flutter/material.dart';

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
  IconData? icon,
}) async {
  final color = danger ? AppColors.danger : AppColors.primary;
  final result = await showDialog<bool>(
    context: context,
    builder: (dialog) => Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(
                  icon ??
                      (danger
                          ? Icons.warning_amber_rounded
                          : Icons.help_outline_rounded),
                  color: color,
                  size: 28,
                ),
              ),
              const SizedBox(height: 16),
              Text(title,
                  textAlign: TextAlign.center,
                  style: Theme.of(dialog).dialogTheme.titleTextStyle),
              const SizedBox(height: 8),
              Text(message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textMuted)),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(dialog, false),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: color),
                      onPressed: () => Navigator.pop(dialog, true),
                      child: Text(confirmLabel,
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
  return result ?? false;
}

/// Runs a backend action with a progress overlay and shows the outcome.
Future<bool> runAction(
    BuildContext context, Future<String> Function() action) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final messenger = ScaffoldMessenger.of(context);
  final progress = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: Center(child: CircularProgressIndicator()),
    ),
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
Future<bool> confirmAndRun(
  BuildContext context, {
  required String title,
  required String message,
  required Future<String> Function() action,
  bool danger = false,
}) async {
  final ok = await confirm(context,
      title: title, message: message, confirmLabel: title, danger: danger);
  if (!ok || !context.mounted) return false;
  return runAction(context, action);
}
