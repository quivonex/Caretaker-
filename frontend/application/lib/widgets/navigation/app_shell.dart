import 'package:flutter/material.dart';

import '../assistant/assistant_fab.dart';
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
  Widget build(BuildContext context) {
    final shell = useSimpleDesign
        ? simple.AppShell(title: title, items: items, selected: selected)
        : useCaretakerDesign(context)
            ? caretaker.AppShell(title: title, items: items, selected: selected)
            : admin.AppShell(title: title, items: items, selected: selected);
    // Floating AI assistant (robot with "AI" badge) above the bottom bar.
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Stack(
      children: [
        Positioned.fill(child: shell),
        Positioned(right: 12, bottom: bottom + 148, child: const AssistantFab()),
      ],
    );
  }
}
