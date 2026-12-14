import 'package:flutter/material.dart';

import '../common/design_variant.dart';
import 'nav_item.dart';
import '../simple/simple_design.dart' as simple;
import 'quick_access_admin.dart' as admin;
import 'quick_access_caretaker.dart' as caretaker;

/// Value returned by [showQuickAccess] when log out is chosen.
const String quickAccessLogout = 'logout';

/// Quick access menu; see [useCaretakerDesign] for which design is shown.
Future<String?> showQuickAccess(
  BuildContext context,
  String title,
  List<NavItem> items, {
  String? selectedPath,
}) =>
    useSimpleDesign
        ? simple.showQuickAccess(context, title, items,
            selectedPath: selectedPath)
        : useCaretakerDesign(context)
        ? caretaker.showQuickAccess(context, title, items,
            selectedPath: selectedPath)
        : admin.showQuickAccess(context, title, items);
