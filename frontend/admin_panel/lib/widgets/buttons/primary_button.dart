import 'package:flutter/material.dart';

import 'gradient_button.dart';

/// Full width button with a progress indicator.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) => GradientButton(
        label: label,
        onPressed: onPressed,
        busy: busy,
        expand: true,
        height: 46,
      );
}
