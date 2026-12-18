import 'package:flutter/material.dart';

/// One section of the app. The list for a role is also its access list.
class NavItem {
  const NavItem(this.path, this.label, this.icon, this.builder,
      {this.group = 'Main menu', this.description, this.inMenu = true});

  final String path;
  final String label;
  final IconData icon;
  final WidgetBuilder builder;

  /// Heading of the sidebar block this section belongs to.
  final String group;

  /// One line shown below the page title.
  final String? description;

  /// False keeps the page reachable (top bar, links) but out of the sidebar.
  final bool inMenu;
}

/// Opens a section; the dashboard ("/") always stays below it.
void goTo(BuildContext context, String path) {
  final navigator = Navigator.of(context);
  if (path == '/') {
    navigator.pushNamedAndRemoveUntil('/', (_) => false);
  } else {
    navigator.pushNamedAndRemoveUntil(
        path, (route) => route.settings.name == '/');
  }
}
