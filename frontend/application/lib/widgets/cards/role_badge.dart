import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';
import '../common/brand_mark.dart';

/// Large tonal pill with the account role.
class RoleBadge extends StatelessWidget {
  const RoleBadge(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.tonal,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(kAppLogo, width: 20, height: 20),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppColors.primaryDark, fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
      );
}
