import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';

/// Path of the full CareTaker logo (symbol and wordmark).
const String logoFullAsset = 'assets/images/logo_full.png';

/// Path of the CareTaker symbol only (house, carer and patient).
const String logoMarkAsset = 'assets/images/logo_mark.png';

/// White rounded tile with the CareTaker symbol.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(size * 0.3),
          border: Border.all(color: AppColors.tonalBorder),
          boxShadow: AppColors.cardShadow,
        ),
        child: Image.asset(
          logoMarkAsset,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
          semanticLabel: 'CareTaker',
        ),
      );
}

/// Full logo shown at the top of the sign in screens.
class BrandBadge extends StatelessWidget {
  const BrandBadge({super.key, this.width = 190});

  final double width;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'CareTaker',
        image: true,
        child: Image.asset(
          logoFullAsset,
          width: width,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
        ),
      );
}

/// "Care" in navy and "Taker" in teal, like the logo wordmark.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.fontSize = 20, this.onDark = false});

  final double fontSize;

  /// Use light colours on a dark background.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleLarge?.copyWith(
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        );
    return Text.rich(
      TextSpan(children: [
        TextSpan(
            text: 'Care',
            style: TextStyle(color: onDark ? Colors.white : AppColors.navy)),
        TextSpan(
            text: 'Taker',
            style: TextStyle(
                color: onDark ? const Color(0xFF587CE0) : AppColors.secondary)),
      ]),
      style: style,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
