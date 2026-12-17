import 'package:flutter/material.dart';

/// One section of the app. The list for a role is also its access list.
class NavItem {
  const NavItem(this.path, this.label, this.icon, this.builder,
      {this.primary = false,
      this.tabLabel,
      this.selectedIcon,
      this.inMenu = true});

  final String path;
  final String label;
  final IconData icon;
  final WidgetBuilder builder;

  /// Filled icon used while the tab is selected.
  final IconData? selectedIcon;

  /// Shown in the bottom bar.
  final bool primary;

  /// Shorter label for the bottom bar.
  final String? tabLabel;

  /// Listed in the side menu. False = reachable only from its own screen
  /// (bottom bar, profile, dashboard ...).
  final bool inMenu;
}

/// Route argument that switches tabs without a page animation.
const String tabSwitch = 'tab';

/// Opens a main section with only the dashboard beneath it.
/// Detail pages use Navigator.push separately to preserve their parent page.
Future<void> goTo(BuildContext context, String path) async {
  if (path == '/') {
    switchTab(context, path);
  } else {
    await Navigator.of(context).pushNamedAndRemoveUntil<void>(
      path,
      (route) => route.settings.name == '/',
    );
  }
}

/// Bottom bar navigation; the home page always stays below other tabs.
void switchTab(BuildContext context, String path) {
  Navigator.of(context).pushNamedAndRemoveUntil(
    path,
    (route) => path != '/' && route.settings.name == '/',
    arguments: tabSwitch,
  );
}
