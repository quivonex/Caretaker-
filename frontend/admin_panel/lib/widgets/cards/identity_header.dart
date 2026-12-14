import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import '../common/status_chip.dart';
import 'admin_card.dart';
import 'profile_photo.dart';

/// Card with the photo, name and role of the account.
class IdentityHeader extends StatelessWidget {
  const IdentityHeader({
    super.key,
    required this.name,
    required this.email,
    required this.role,
    this.photoPath,
  });

  final String name;
  final String email;
  final String role;
  final String? photoPath;

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      padding: const EdgeInsets.all(22),
      child: Row(
        children: [
          ProfilePhoto(path: photoPath, radius: 36),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 20,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(email,
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 13)),
                const SizedBox(height: 10),
                TonalPill(role, icon: Icons.verified_user_rounded),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
