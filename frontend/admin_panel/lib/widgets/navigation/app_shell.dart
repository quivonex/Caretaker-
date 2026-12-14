import 'package:flutter/material.dart';

import '../app_bars/page_header.dart';
import 'nav_item.dart';
import 'side_menu.dart';
import 'top_bar.dart';

/// Frame of the panel: dark sidebar (or drawer) and a white top bar.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.items, required this.selected});

  /// Below this width the sidebar becomes a drawer.
  static const double drawerBreakpoint = 1024;

  /// Below this width the sidebar starts with icons only.
  static const double expandedBreakpoint = 1280;

  final List<NavItem> items;
  final NavItem selected;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  /// The user's choice; null follows the screen width.
  static bool? _collapsed;

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final selected = widget.selected;
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < AppShell.drawerBreakpoint;
    final collapsed = _collapsed ?? width < AppShell.expandedBreakpoint;
    final onDashboard = selected.path == '/';

    return Scaffold(
      drawer: compact
          ? Drawer(
              width: 260,
              shape: const RoundedRectangleBorder(),
              child: SideMenu(items: items, selected: selected, inDrawer: true),
            )
          : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!compact)
            SizedBox(
              width: collapsed ? 68 : 250,
              child: SideMenu(
                  items: items, selected: selected, collapsed: collapsed),
            ),
          Expanded(
            child: Column(
              children: [
                Builder(
                  builder: (context) => TopBar(
                    items: items,
                    selected: selected,
                    onMenu: () {
                      if (compact) {
                        Scaffold.of(context).openDrawer();
                      } else {
                        setState(() => _collapsed = !collapsed);
                      }
                    },
                  ),
                ),
                Expanded(
                  child: PageHeaderScope(
                    title: onDashboard ? null : selected.label,
                    subtitle: selected.description,
                    child: KeyedSubtree(
                      key: ValueKey<String>(selected.path),
                      child: Builder(builder: selected.builder),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
