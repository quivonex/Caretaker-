import 'package:flutter/material.dart';

import '../common/design_variant.dart';
import 'bottom_bar_admin.dart' as admin;
import 'bottom_bar_caretaker.dart' as caretaker;
import 'nav_item.dart';
import '../simple/simple_design.dart' as simple;

/// Bottom navigation; see [useCaretakerDesign] for which design is shown.
class BottomBar extends StatelessWidget {
  const BottomBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<NavItem> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => useSimpleDesign
      ? simple.BottomBar(
          tabs: tabs, selectedIndex: selectedIndex, onSelected: onSelected)
      : useCaretakerDesign(context)
      ? caretaker.BottomBar(
          tabs: tabs, selectedIndex: selectedIndex, onSelected: onSelected)
      : admin.BottomBar(
          tabs: tabs, selectedIndex: selectedIndex, onSelected: onSelected);
}
