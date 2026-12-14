import 'package:flutter/material.dart';

import '../common/design_variant.dart';
import 'calendar_banner_admin.dart' as admin;
import 'calendar_banner_caretaker.dart' as caretaker;

/// Calendar banner; see [useCaretakerDesign] for which design is shown.
class CalendarBanner extends StatelessWidget {
  const CalendarBanner({
    super.key,
    required this.title,
    required this.message,
    this.onTap,
  });

  final String title;
  final String message;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => useCaretakerDesign(context)
      ? caretaker.CalendarBanner(title: title, message: message, onTap: onTap)
      : admin.CalendarBanner(title: title, message: message, onTap: onTap);
}
