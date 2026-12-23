import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';

/// Small rounded status / meta pill.
class TonalPill extends StatelessWidget {
  const TonalPill(
    this.label, {
    super.key,
    this.icon,
    this.background = AppColors.tonal,
    this.foreground = AppColors.primary,
    this.dot = false,
  });

  final String label;
  final IconData? icon;
  final Color background;
  final Color foreground;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    // Bounded width so the inner Flexible never sees infinite constraints.
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 260),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dot) ...[
              Container(
                width: 6,
                height: 6,
                decoration:
                    BoxDecoration(color: foreground, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
            ],
            if (icon != null) ...[
              Icon(icon, size: 13, color: foreground),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pill coloured by a backend status value.
class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});

  final String status;

  @override
  Widget build(BuildContext context) {
    final statusColor = AppColors.status(status.trim().toUpperCase());

    return TonalPill(
      Fmt.label(status.trim()),
      dot: true,
      background: Color.alphaBlend(
        statusColor.withValues(alpha: 0.12),
        Colors.white,
      ),
      foreground: Color.lerp(statusColor, Colors.black, 0.35)!,
    );
  }
}