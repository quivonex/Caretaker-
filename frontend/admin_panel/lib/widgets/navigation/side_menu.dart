import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../cards/admin_card.dart';
import '../common/app_scope.dart';
import '../common/brand_mark.dart';
import '../dialogs/logout_dialog.dart';
import 'nav_item.dart';

/// Dark sidebar with collapsible groups.
/// [collapsed] shows only the icons, with tooltips.
class SideMenu extends StatefulWidget {
  const SideMenu({
    super.key,
    required this.items,
    required this.selected,
    this.collapsed = false,
    this.inDrawer = false,
  });

  /// Group whose items are always visible and have no heading.
  static const String mainGroup = 'Main menu';

  final List<NavItem> items;
  final NavItem selected;
  final bool collapsed;
  final bool inDrawer;

  @override
  State<SideMenu> createState() => _SideMenuState();
}

class _SideMenuState extends State<SideMenu> {
  /// Kept between pages so the menu stays as the user left it.
  static double _offset = 0;
  static final Set<String> _closed = <String>{};

  late final ScrollController _scroll =
      ScrollController(initialScrollOffset: _offset);

  @override
  void initState() {
    super.initState();
    _closed.remove(widget.selected.group);
    _scroll.addListener(() => _offset = _scroll.offset);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _open(NavItem item) {
    final path = item.path;
    final current = widget.selected.path;
    final navigator = Navigator.of(context);
    if (widget.inDrawer) Scaffold.of(context).closeDrawer();
    if (path != current) goTo(navigator.context, path);
  }

  Widget _brand() => SizedBox(
        height: 64,
        child: Row(
          mainAxisAlignment: widget.collapsed
              ? MainAxisAlignment.center
              : MainAxisAlignment.start,
          children: [
            if (!widget.collapsed) const SizedBox(width: 18),
            const BrandMark(size: 38),
            if (!widget.collapsed) ...[
              const SizedBox(width: 12),
              const Expanded(child: BrandWordmark(fontSize: 18, onDark: true)),
            ],
          ],
        ),
      );

  Widget _tile(NavItem item) {
    final active = item.path == widget.selected.path;
    final color = active ? Colors.white : AppColors.sidebarText;
    final radius = BorderRadius.circular(8);
    final tile = Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: active
                ? const LinearGradient(
                    colors: [AppColors.primary, AppColors.secondaryDark])
                : null,
          ),
          child: InkWell(
          borderRadius: radius,
          hoverColor: AppColors.sidebarHover,
          onTap: () => _open(item),
          child: SizedBox(
            height: 40,
            child: widget.collapsed
                ? Center(child: Icon(item.icon, size: 20, color: color))
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        if (active) ...[
                          Container(
                            width: 3,
                            height: 18,
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 9),
                        ],
                        Icon(item.icon, size: 19, color: color),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            item.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: color,
                              fontWeight:
                                  active ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
        ),
      ),
    );
    return widget.collapsed
        ? Tooltip(message: item.label, child: tile)
        : tile;
  }

  Widget _heading(String group) {
    final open = !_closed.contains(group);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      hoverColor: AppColors.sidebarHover,
      onTap: () => setState(() {
        if (open) {
          _closed.add(group);
        } else {
          _closed.remove(group);
        }
      }),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 14, 10, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                group.toUpperCase(),
                style: const TextStyle(
                  fontSize: 10.5,
                  letterSpacing: 1.1,
                  fontWeight: FontWeight.w700,
                  color: AppColors.sidebarMuted,
                ),
              ),
            ),
            Icon(
              open
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              size: 17,
              color: AppColors.sidebarMuted,
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _entries() {
    final entries = <Widget>[];
    String? group;
    for (final item in widget.items) {
      if (item.group != group) {
        group = item.group;
        if (group != SideMenu.mainGroup) {
          entries.add(widget.collapsed
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Divider(height: 1, color: AppColors.sidebarHover),
                )
              : _heading(item.group));
        }
      }
      if (widget.collapsed || !_closed.contains(item.group)) {
        entries.add(_tile(item));
      }
    }
    return entries;
  }

  Widget _footer() {
    final session = AppScope.of(context).session;
    final user = session.user;
    final name = user?.displayName ?? '';
    final logout = IconButton(
      tooltip: 'Log out',
      icon: const Icon(Icons.logout_rounded,
          size: 19, color: AppColors.sidebarText),
      onPressed: () async {
        if (await confirmLogout(context)) await session.logout();
      },
    );
    if (widget.collapsed) {
      return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8), child: logout);
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      child: Row(
        children: [
          InitialAvatar(name),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600)),
                Text(Fmt.label(user?.role),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppColors.sidebarMuted, fontSize: 11)),
              ],
            ),
          ),
          logout,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.sidebar,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _brand(),
            const Divider(height: 1, color: AppColors.sidebarHover),
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _entries(),
                ),
              ),
            ),
            const Divider(height: 1, color: AppColors.sidebarHover),
            _footer(),
          ],
        ),
      ),
    );
  }
}
