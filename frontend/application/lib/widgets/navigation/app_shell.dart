import 'package:flutter/material.dart';

import '../common/design_variant.dart';
import 'app_shell_admin.dart' as admin;
import 'app_shell_caretaker.dart' as caretaker;
import 'nav_item.dart';
import '../simple/simple_design.dart' as simple;

/// Frame of every section; see [useCaretakerDesign] for which design is shown.
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.title,
    required this.items,
    required this.selected,
  });

  final String title;
  final List<NavItem> items;
  final NavItem selected;

  @override
  Widget build(BuildContext context) => useSimpleDesign
      ? simple.AppShell(title: title, items: items, selected: selected)
      : useCaretakerDesign(context)
          ? caretaker.AppShell(title: title, items: items, selected: selected)
          : admin.AppShell(title: title, items: items, selected: selected);
}
