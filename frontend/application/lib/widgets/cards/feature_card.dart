import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';
import '../common/status_chip.dart';

/// Large gradient card for one record, with an optional progress panel.
class FeatureCard extends StatelessWidget {
  const FeatureCard({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.pill,
    this.status,
    this.description,
    this.progress,
    this.buttonLabel = 'View details',
    this.tint = 0,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  /// Neutral pill shown next to the status.
  final String? pill;
  final String? status;
  final String? description;

  /// 0 to 1; shown as a progress panel when given.
  final double? progress;

  final String buttonLabel;

  /// Picks one of the card tints.
  final int tint;

  static const List<List<Color>> _tints = [
    [Color(0xFFA3C3BF), Color(0xFFF0F6F5), Color(0xFFBFE2DD)],
    [Color(0xFFD0E8E5), Color(0xFFF3FAF9), Color(0xFFE5F2F1)],
  ];

  Widget _panel(List<Widget> children) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.82),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(22);
    final value = progress;
    final text = description;
    final label = pill;
    final state = status;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _tints[tint % _tints.length],
        ),
        borderRadius: radius,
        border: Border.all(
            color: Colors.white.withValues(alpha: 0.95), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: const Color(0xDFFFFFFF),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(icon, size: 32, color: AppColors.primary),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleLarge),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (label != null && label.isNotEmpty)
                                TonalPill(label,
                                    background: Colors.white
                                        .withValues(alpha: 0.85)),
                              if (state != null) StatusChip(state),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded,
                        color: AppColors.textSubtle),
                  ],
                ),
                if (text != null && text.trim().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium
                          ?.copyWith(color: AppColors.textMuted)),
                ],
                if (value != null) ...[
                  const SizedBox(height: 14),
                  _panel([
                    Row(
                      children: [
                        Expanded(
                          child: Text('Request progress',
                              style: textTheme.labelMedium),
                        ),
                        Text('${(value * 100).round()}% completed',
                            style: textTheme.labelLarge
                                ?.copyWith(color: AppColors.primary)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: value,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(8),
                      backgroundColor: AppColors.tonal,
                    ),
                  ]),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryDark,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 44),
                    ),
                    onPressed: onTap,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(buttonLabel),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
