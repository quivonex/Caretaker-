import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../cards/admin_card.dart';
import '../common/app_scope.dart';
import '../dialogs/logout_dialog.dart';
import 'nav_item.dart';
import 'side_menu.dart';

/// White bar: menu button, breadcrumbs, page search, notifications, account.
class TopBar extends StatelessWidget {
  const TopBar({
    super.key,
    required this.items,
    required this.selected,
    required this.onMenu,
  });

  final List<NavItem> items;
  final NavItem selected;
  final VoidCallback onMenu;

  bool _has(String path) => items.any((i) => i.path == path);

  Widget _crumbs(BuildContext context) {
    const muted = TextStyle(color: AppColors.textMuted, fontSize: 13);
    const separator = Padding(
      padding: EdgeInsets.symmetric(horizontal: 6),
      child: Icon(Icons.chevron_right_rounded,
          size: 16, color: AppColors.textSubtle),
    );
    final home = selected.path == '/';
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          if (!home) ...[
            InkWell(
              onTap: () => goTo(context, '/'),
              child: const Text('Home', style: muted),
            ),
            separator,
            if (selected.group != SideMenu.mainGroup) ...[
              Text(selected.group, style: muted),
              separator,
            ],
          ],
          Text(
            selected.label,
            style: const TextStyle(
                color: AppColors.text,
                fontSize: 13,
                fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return Material(
      color: AppColors.surface,
      shape: const Border(bottom: BorderSide(color: AppColors.border)),
      child: SafeArea(
        bottom: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Menu',
                  icon: const Icon(Icons.menu_rounded),
                  onPressed: onMenu,
                ),
                const SizedBox(width: 8),
                Expanded(child: _crumbs(context)),
                if (width >= 1100) ...[
                  _PageSearch(items: items, selected: selected),
                  const SizedBox(width: 12),
                ],
                if (_has('/notifications'))
                  IconButton(
                    tooltip: 'Notifications',
                    icon: const Icon(Icons.notifications_none_rounded),
                    onPressed: () {
                      if (selected.path != '/notifications') {
                        goTo(context, '/notifications');
                      }
                    },
                  ),
                const SizedBox(width: 8),
                _AccountMenu(hasProfile: _has('/profile'), wide: width >= 760),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Jumps to a section by typing its name.
class _PageSearch extends StatelessWidget {
  const _PageSearch({required this.items, required this.selected});

  final List<NavItem> items;
  final NavItem selected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 280,
      child: Autocomplete<NavItem>(
        displayStringForOption: (item) => item.label,
        optionsBuilder: (value) {
          final query = value.text.trim().toLowerCase();
          if (query.isEmpty) return const Iterable<NavItem>.empty();
          return items.where(
              (i) => i.inMenu && i.label.toLowerCase().contains(query));
        },
        onSelected: (item) {
          if (item.path != selected.path) goTo(context, item.path);
        },
        fieldViewBuilder: (_, controller, focus, submit) => TextField(
          controller: controller,
          focusNode: focus,
          onSubmitted: (_) => submit(),
          decoration: const InputDecoration(
            hintText: 'Go to page...',
            prefixIcon: Icon(Icons.search_rounded, size: 19),
            isDense: true,
            fillColor: AppColors.fieldFill,
          ),
        ),
        optionsViewBuilder: (_, onSelected, options) => Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 6,
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(maxWidth: 280, maxHeight: 320),
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 6),
                shrinkWrap: true,
                children: [
                  for (final item in options)
                    ListTile(
                      dense: true,
                      leading: Icon(item.icon, size: 19),
                      title: Text(item.label),
                      onTap: () => onSelected(item),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountMenu extends StatelessWidget {
  const _AccountMenu({required this.hasProfile, required this.wide});

  final bool hasProfile;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context).session;
    final user = session.user;
    final name = user?.displayName ?? '';
    final isLargeText = MediaQuery.textScalerOf(context).scale(1.0) >= 1.5;
    return PopupMenuButton<String>(
      tooltip: 'Account',
      offset: const Offset(0, 48),
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      onSelected: (value) async {
        if (value == 'profile') {
          goTo(context, '/profile');
        } else if (await confirmLogout(context)) {
          await session.logout();
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name,
                  style: const TextStyle(
                      color: AppColors.text, fontWeight: FontWeight.w700)),
              Text(user?.email ?? '',
                  style: const TextStyle(
                      color: AppColors.textMuted, fontSize: 12)),
            ],
          ),
        ),
        const PopupMenuDivider(),
        if (hasProfile)
          const PopupMenuItem<String>(
            value: 'profile',
            child: Row(children: [
              Icon(Icons.person_outline, size: 19),
              SizedBox(width: 10),
              Text('My profile'),
            ]),
          ),
        const PopupMenuItem<String>(
          value: 'logout',
          child: Row(children: [
            Icon(Icons.logout_rounded, size: 19, color: AppColors.danger),
            SizedBox(width: 10),
            Text('Log out', style: TextStyle(color: AppColors.danger)),
          ]),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InitialAvatar(name),
            if (wide) ...[
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 180),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                    if (!isLargeText)
                      Text(Fmt.label(user?.role),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: AppColors.textMuted, fontSize: 11)),
                  ],
                ),
              ),
              const Icon(Icons.expand_more_rounded,
                  size: 19, color: AppColors.textMuted),
            ],
          ],
        ),
      ),
    );
  }
}
