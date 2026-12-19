import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// When previewed in a desktop browser the app is shown at phone size.
/// On Android and iOS the child is returned unchanged.
class PhoneFrame extends StatelessWidget {
  const PhoneFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (!kIsWeb || media.size.width <= 600) return child;
    final height = (media.size.height - 32).clamp(320.0, 880.0).toDouble();
    const width = 412.0;
    return ColoredBox(
      color: const Color(0xFF121918),
      child: Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: SizedBox(
            width: width,
            height: height,
            child: MediaQuery(
              data: media.copyWith(size: Size(width, height)),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
