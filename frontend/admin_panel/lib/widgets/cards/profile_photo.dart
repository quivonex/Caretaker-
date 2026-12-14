import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../utils/app_colors.dart';

/// Photo from the backend media folder.
class ProfilePhoto extends StatelessWidget {
  const ProfilePhoto({super.key, required this.path, this.radius = 48});

  final String? path;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final value = path;
    final fallback =
        Icon(Icons.person_rounded, size: radius, color: AppColors.primary);
    return Center(
      widthFactor: 1,
      heightFactor: 1,
      child: CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.tonal,
        child: value == null
            ? fallback
            : ClipOval(
                child: Image.network(
                  AppConfig.mediaUrl(value),
                  width: radius * 2,
                  height: radius * 2,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => fallback,
                ),
              ),
      ),
    );
  }
}
