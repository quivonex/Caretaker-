import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import '../buttons/gradient_button.dart';
import '../cards/admin_card.dart';

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) => const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      );
}

class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AdminIconTile(icon, size: 64, color: AppColors.primary),
            const SizedBox(height: 16),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: AppColors.textMuted, fontSize: 14)),
            if (onAction != null) ...[
              const SizedBox(height: 18),
              GradientButton(
                onPressed: onAction,
                icon: Icons.refresh_rounded,
                label: actionLabel ?? 'Try again',
              ),
            ],
          ],
        ),
      ),
    );
  }
}
