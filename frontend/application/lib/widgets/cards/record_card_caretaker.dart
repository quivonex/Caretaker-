import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';
import '../common/status_chip.dart';
import 'premium_card.dart';

/// List card: meta pills, title, description and a footer with a button.
class RecordCard extends StatelessWidget {
  const RecordCard({
    super.key,
    required this.title,
    this.reference,
    required this.onTap,
    this.subtitle,
    this.status,
    this.pills = const <String>[],
  });

  final String title;
  final String? reference;
  final VoidCallback onTap;
  final String? subtitle;
  final String? status;
  final List<String> pills;

  static String _initials(String value) {
    final parts = value
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '#';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final description = subtitle;
    final state = status;
    return PremiumCard(
      onTap: onTap,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (pills.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (var i = 0; i < pills.length; i++)
                  TonalPill(
                    pills[i],
                    dot: i == 0,
                    icon: i == 0 ? null : Icons.info_outline_rounded,
                    background: i == 0 ? AppColors.tonal : AppColors.warningBg,
                    foreground: i == 0 ? AppColors.primary : AppColors.warning,
                  ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (description != null && description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
            ),
          ],
          const SizedBox(height: 10),
          const Divider(height: 1),
          const SizedBox(height: 8),
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.primaryDark,
                child: Text(
                  _initials(title),
                  style: textTheme.labelLarge?.copyWith(color: Colors.white),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (state != null) StatusChip(state),
                    if (reference case final value?) ...[
                      if (state != null) const SizedBox(height: 3),
                      Text(value, style: textTheme.bodySmall),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  shape: const StadiumBorder(),
                ),
                onPressed: onTap,
                child: const Text('View details'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
