import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';

/// Labelled text input with an optional password visibility toggle.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.password = false,
    this.keyboardType,
    this.validator,
    this.icon,
    this.errorText,
    this.onSubmitted,
    this.showLabel = true,
  });

  final TextEditingController controller;
  final String label;
  final bool password;
  final TextInputType? keyboardType;
  final String? Function(String? value)? validator;
  final IconData? icon;
  final String? errorText;
  final ValueChanged<String>? onSubmitted;

  /// Without a label above, the label is used as the hint.
  final bool showLabel;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _hidden = widget.password;

  IconData get _defaultIcon {
    if (widget.password) return Icons.lock_outline_rounded;
    final type = widget.keyboardType;
    if (type == TextInputType.emailAddress) return Icons.mail_outline_rounded;
    if (type == TextInputType.phone) return Icons.call_outlined;
    if (type == TextInputType.number) return Icons.pin_outlined;
    return Icons.person_outline_rounded;
  }

  OutlineInputBorder _border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) {
    final hint = widget.label.replaceAll('*', '').trim().toLowerCase();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showLabel) ...[
          Text(widget.label,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text)),
          const SizedBox(height: 8),
        ],
        TextFormField(
          controller: widget.controller,
          obscureText: _hidden,
          keyboardType: widget.keyboardType,
          validator: trValidator(widget.validator),
          onFieldSubmitted: widget.onSubmitted,
          decoration: InputDecoration(
            hintText: tr(widget.showLabel ? 'Enter your $hint' : widget.label),
            filled: true,
            fillColor: AppColors.surface,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
            border: _border(AppColors.border),
            enabledBorder: _border(AppColors.border),
            focusedBorder: _border(AppColors.primary, 1.6),
            errorBorder: _border(AppColors.danger),
            focusedErrorBorder: _border(AppColors.danger, 2),
            errorText: tr(widget.errorText),
            errorMaxLines: 4,
            prefixIcon: Icon(widget.icon ?? _defaultIcon),
            suffixIcon: widget.password
                ? IconButton(
                    color: AppColors.primary,
                    icon: Icon(_hidden
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _hidden = !_hidden),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}
