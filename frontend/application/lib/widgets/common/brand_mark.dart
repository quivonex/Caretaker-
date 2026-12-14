import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';

/// Path of the CareTaker logo used across the app.
const String kAppLogo = 'assets/images/logo.png';

/// The CareTaker logo on a small white rounded tile.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.06),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(size * 0.3),
          border: Border.all(color: AppColors.border),
          boxShadow: AppColors.cardShadow,
        ),
        child: Image.asset(kAppLogo, fit: BoxFit.contain),
      );
}

/// Large logo of the sign in screens.
class BrandBadge extends StatelessWidget {
  const BrandBadge({super.key, this.size = 132});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.05),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(size * 0.26),
          boxShadow: AppColors.heroShadow,
        ),
        child: Image.asset(kAppLogo, fit: BoxFit.contain),
      );
}
