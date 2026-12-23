import 'package:flutter/material.dart' hide Text;
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/tr_text.dart';
import '../../../utils/app_colors.dart';
import '../../../widgets/dialogs/dialogs.dart';
import '../../../widgets/simple/motion.dart';

/// Small helpers shared by the caretaker admin screens.

/// "icon  text" line used inside cards.
class InfoLine extends StatelessWidget {
  const InfoLine(this.icon, this.text, {super.key});

  final IconData icon;
  final String? text;

  @override
  Widget build(BuildContext context) {
    if (text == null || text!.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: Accents.of(icon)),
          const SizedBox(width: 8),
          Expanded(child: Text(text!, style: Theme.of(context).textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

/// Neutral rounded label (e.g. "Accepted by Asha").
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.color = AppColors.textMuted});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.fieldFill,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(text,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(color: color)),
      );
}

/// Two numbers side by side (e.g. Paid / Pending).
class AmountTile extends StatelessWidget {
  const AmountTile(this.label, this.value, {super.key, this.color = AppColors.text});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = color == AppColors.text ? AppColors.primary : color;
    return Expanded(
      child: FadeInUp(
        child: HoverLift(
          radius: 12,
          accent: c,
          press: false,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
            decoration: BoxDecoration(
              color: Color.alphaBlend(c.withValues(alpha: .07), Colors.white),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: c.withValues(alpha: .22)),
            ),
            child: Column(
              children: [
                // Shrinks long amounts instead of cutting them ("₹ 50...").
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(value,
                      maxLines: 1,
                      style: t.titleMedium
                          ?.copyWith(color: c, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 2),
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: t.bodySmall?.copyWith(fontSize: 12)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> openLink(BuildContext context, Uri uri) async {
  var ok = false;
  try {
    ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    ok = false;
  }
  if (!ok && context.mounted) showMessage(context, 'Could not open this.', error: true);
}

String apiDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Empty list message.
class EmptyNote extends StatelessWidget {
  const EmptyNote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Text(text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium),
      );
}
