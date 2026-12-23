// Simple, sober "Fresh Teal" design used by every role.
//
// White top bar with a hairline border, white side menu, flat cards with
// hairline borders and pill buttons. Home: greeting, teal banner, a list
// of actions with a short hint each, recent activity and an overview.
// All colours come from AppColors. The older "admin" and
// "caretaker" designs are kept in the project but are no longer shown
// (see the dispatchers in widgets/cards and widgets/navigation).
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../cards/dashboard_view.dart' show DashboardData;
import '../cards/stat_card.dart' show Stat;
import '../common/app_scope.dart';
import '../common/async_view.dart';
import '../common/language_button.dart';
import '../dialogs/logout.dart';
import '../navigation/nav_item.dart';
import 'motion.dart';

const String _logout = 'logout';
const String _language = 'language';

// ---------------------------------------------------------------------------
// Building blocks
// ---------------------------------------------------------------------------

/// White card with a faint border. Lifts a little on hover, presses in on
/// tap and fades in the first time it is shown.
class SimpleCard extends StatelessWidget {
  const SimpleCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.color = AppColors.surface,
    this.hover = true,
    this.animate = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color color;
  final bool hover;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    Widget card = Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: AppColors.border.withValues(alpha: .75)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        hoverColor: AppColors.primary.withValues(alpha: .03),
        child: Padding(padding: padding, child: child),
      ),
    );
    if (hover) card = HoverLift(press: onTap != null, child: card);
    if (animate) card = FadeInUp(child: card);
    return card;
  }
}

/// Small section title used on dashboards.
class SimpleSectionTitle extends StatelessWidget {
  const SimpleSectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 20, 2, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Top bar
// ---------------------------------------------------------------------------

/// 64px white bar with a hairline bottom border: back or menu button, an
/// optional logo, a bold title with an optional line under it, and teal
/// action icons.
class TopBar extends StatelessWidget implements PreferredSizeWidget {
  const TopBar({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions = const <Widget>[],
    this.brand = false,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> actions;

  /// Shows the logo before the title.
  final bool brand;

  static const double height = 64;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: brand ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Container(
        height: top + height,
        padding: EdgeInsets.only(
          top: top,
          left: leading == null ? 16 : 4,
          right: 4,
        ),
        // Home: teal bar that runs into the dashboard header.
        decoration: brand
            ? const BoxDecoration(color: AppColors.primaryDark)
            : const BoxDecoration(
                color: AppColors.surface,
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
        child: IconTheme(
          data: IconThemeData(
              color: brand ? Colors.white : AppColors.primary),
          child: Row(
            children: [
              if (leading != null) leading!,
              if (brand) ...[
                const SizedBox(width: 2),
                Container(
                  width: 36,
                  height: 36,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Image.asset('assets/images/logo.png'),
                ),
                const SizedBox(width: 10),
              ] else
                const SizedBox(width: 4),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.headlineSmall?.copyWith(
                          fontSize: 19, color: brand ? Colors.white : null),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall?.copyWith(
                            fontSize: 12, color: brand ? Colors.white70 : null),
                      ),
                  ],
                ),
              ),
              ...actions,
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// App shell
// ---------------------------------------------------------------------------

class AppShell extends StatefulWidget {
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
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  DateTime? _lastBack;

  void _confirmExit() {
    final now = DateTime.now();
    final previous = _lastBack;
    if (previous != null &&
        now.difference(previous) < const Duration(seconds: 2)) {
      SystemNavigator.pop();
      return;
    }
    _lastBack = now;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Press back again to exit'),
          duration: Duration(seconds: 2),
        ),
      );
  }

  Future<void> _menu() async {
    final choice = await showQuickAccess(
      context,
      widget.title,
      widget.items,
      selectedPath: widget.selected.path,
    );
    if (choice == null || !mounted) return;
    if (choice == _logout) {
      await confirmLogout(context);
    } else if (choice == _language) {
      await showLanguagePicker(context);
    } else if (choice != widget.selected.path) {
      if (widget.items.any((i) => i.path == choice && i.primary)) {
        switchTab(context, choice);
      } else {
        goTo(context, choice);
      }
    }
  }

  void _back() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      switchTab(context, '/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final tabs = widget.items.where((i) => i.primary).toList();
    final tabIndex = tabs.indexWhere((i) => i.path == selected.path);
    final isHome = selected.path == '/';
    final has = widget.items.map((i) => i.path).toSet();

    return PopScope(
      canPop: !isHome,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && isHome) _confirmExit();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: TopBar(
          brand: isHome,
          title: isHome ? 'CareTaker' : selected.label,
          subtitle: isHome ? 'Care Today... Better Tomorrow' : null,
          leading: isHome
              ? IconButton(
                  tooltip: tr('Menu'),
                  icon: const Icon(Icons.menu_rounded),
                  onPressed: _menu,
                )
              : IconButton(
                  tooltip: tr('Back'),
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: _back,
                ),
          actions: [
            if (isHome) const LanguageButton(),
            if (has.contains('/notifications') &&
                selected.path != '/notifications')
              IconButton(
                tooltip: tr('Notifications'),
                icon: const Icon(Icons.notifications_none_rounded),
                onPressed: () => goTo(context, '/notifications'),
              ),
            if (!isHome)
              IconButton(
                tooltip: tr('Menu'),
                icon: const Icon(Icons.menu_rounded),
                onPressed: _menu,
              ),
          ],
        ),
        body: KeyedSubtree(
          key: ValueKey<String>(selected.path),
          child: Builder(builder: selected.builder),
        ),
        bottomNavigationBar: tabs.length < 2
            ? null
            : BottomBar(
                tabs: tabs,
                selectedIndex: tabIndex,
                onSelected: (index) {
                  if (index != tabIndex) switchTab(context, tabs[index].path);
                },
              ),
      ),
    );
  }
}

/// Standard Material 3 navigation bar with a thin top border.
class BottomBar extends StatelessWidget {
  const BottomBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<NavItem> tabs;

  /// -1 when the open page is not one of the tabs.
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final noneSelected = selectedIndex < 0;
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: NavigationBar(
        selectedIndex: noneSelected ? 0 : selectedIndex,
        backgroundColor: AppColors.surface,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: onSelected,
        destinations: [
          for (final t in tabs)
            NavigationDestination(
              icon: Icon(t.icon, color: AppColors.textMuted),
              selectedIcon: Icon(
                t.selectedIcon ?? t.icon,
                color: noneSelected ? AppColors.textMuted : AppColors.primary,
              ),
              label: tr(t.tabLabel ?? t.label),
            ),
        ],
      ),
    );
  }
}

/// Side menu with every section of the role, plus log out.
/// Returns the chosen path, [_logout], or null.
Future<String?> showQuickAccess(
  BuildContext context,
  String title,
  List<NavItem> items, {
  String? selectedPath,
}) {
  final user = AppScope.of(context).session.user;
  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: tr('Close menu'),
    barrierColor: const Color(0x66000000),
    transitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (sheet, _, __) => Align(
      alignment: Alignment.centerLeft,
      child: _SideMenu(
        title: title,
        items: items,
        selectedPath: selectedPath,
        name: user?.displayName ?? title,
        role: Fmt.label(user?.role),
        onPick: (path) => Navigator.pop(sheet, path),
      ),
    ),
    transitionBuilder: (_, animation, __, child) => SlideTransition(
      position: Tween(
        begin: const Offset(-1, 0),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
      child: child,
    ),
  );
}

class _SideMenu extends StatelessWidget {
  const _SideMenu({
    required this.title,
    required this.items,
    required this.selectedPath,
    required this.name,
    required this.role,
    required this.onPick,
  });

  final String title;
  final List<NavItem> items;
  final String? selectedPath;
  final String name;
  final String role;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final width = MediaQuery.sizeOf(context).width * 0.8;
    final top = MediaQuery.paddingOf(context).top;
    Widget tile(
      IconData icon,
      String label,
      String path, {
      Color? color,
      bool selected = false,
    }) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1),
        child: Material(
          color: selected ? AppColors.tonal : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => onPick(path),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 22,
                    color:
                        color ??
                        (selected ? AppColors.primary : AppColors.primaryDeep),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      label,
                      style: t.bodyLarge?.copyWith(
                        color: color ?? AppColors.text,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Material(
      color: Colors.white,
      child: SizedBox(
        width: width > 320 ? 320 : width,
        height: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(20, top + 18, 20, 14),
              child: Row(
                children: [
                  Image.asset('assets/images/logo.png', width: 44, height: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('CareTaker', style: t.titleLarge),
                        Text(
                          'Care Today... Better Tomorrow',
                          style: t.bodySmall?.copyWith(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.tonal,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.surface,
                    foregroundColor: AppColors.primary,
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : '?',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.titleMedium,
                        ),
                        Text(role, style: t.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 6),
                children: [
                  // Notifications open from the bell in the top bar only.
                  for (final item in items)
                    if (item.inMenu && item.path != '/notifications')
                      tile(
                      item.path == selectedPath
                          ? (item.selectedIcon ?? item.icon)
                          : item.icon,
                      item.path == '/' ? 'Dashboard' : item.label,
                      item.path,
                      selected: item.path == selectedPath,
                    ),
                ],
              ),
            ),
            const Divider(),
            tile(Icons.translate_rounded, 'Language', _language),
            tile(
              Icons.logout_rounded,
              'Logout',
              _logout,
              color: AppColors.danger,
            ),
            SizedBox(height: MediaQuery.paddingOf(context).bottom + 8),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Dashboard
// ---------------------------------------------------------------------------

/// Greeting at the top of a home page: "Hello, name", a short line and
/// a role chip.
class HeroCard extends StatelessWidget {
  const HeroCard({
    super.key,
    required this.chip,
    required this.title,
    required this.message,
  });

  /// Role shown in the chip, e.g. "Customer".
  final String chip;

  /// Short line under the greeting.
  final String title;

  /// The greeting, e.g. "Hello, Rahul".
  final String message;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$message \u{1F44B}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                title.replaceAll('\n', ' '),
                style: t.bodyMedium?.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          margin: const EdgeInsets.only(top: 4),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.tonal,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.tonalBorder),
          ),
          child: Text(
            chip,
            style: t.labelSmall?.copyWith(color: AppColors.primaryDark),
          ),
        ),
      ],
    );
  }
}

/// Flat teal banner below the greeting, with an optional white pill
/// button and a care icon on the right.
class HeroBanner extends StatelessWidget {
  const HeroBanner(this.text, {super.key, this.action, this.onAction});

  final String text;

  /// Label of the white button, e.g. "Get Care Now".
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 16, 18),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text,
                  style: t.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
                if (action != null) ...[
                  const SizedBox(height: 14),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primaryDeep,
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      textStyle: t.labelLarge?.copyWith(fontSize: 14),
                    ),
                    onPressed: onAction,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(action!),
                        const SizedBox(width: 6),
                        const Icon(Icons.arrow_forward_rounded, size: 16),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.volunteer_activism_rounded,
              color: Colors.white,
              size: 38,
            ),
          ),
        ],
      ),
    );
  }
}

/// One row of [QuickActionGrid].
class QuickAction {
  const QuickAction(this.icon, this.label, this.onTap, {this.hint});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// One short line that says what the action does.
  final String? hint;
}

/// Rounded square icon on a light tint. Without [color] each icon gets its
/// own stable accent colour, so lists are colourful.
class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, this.size = 44, this.color});

  final IconData icon;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Accents.of(icon);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Accents.soft(c),
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(color: c.withValues(alpha: .18)),
      ),
      child: Icon(icon, color: c, size: size * 0.52),
    );
  }
}

/// The main actions of a home page as one card of easy-to-read rows:
/// icon, name, a short hint and a chevron. Two columns on wide screens.
class QuickActionGrid extends StatelessWidget {
  const QuickActionGrid(
    this.actions, {
    super.key,
    this.title = 'What would you like to do?',
  });

  final List<QuickAction> actions;
  final String title;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget row(QuickAction a) => InkWell(
      onTap: a.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            IconTile(a.icon),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.label, style: t.titleSmall),
                  if (a.hint != null)
                    Text(
                      a.hint!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodySmall,
                    ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSubtle,
            ),
          ],
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SimpleSectionTitle(title),
        SimpleCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < actions.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: 72),
                row(actions[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// One row of "Recent Activity" on the home pages.
class ActivityTile extends StatelessWidget {
  const ActivityTile({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon = Icons.check_rounded,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SimpleCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodySmall,
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          ],
        ),
      ),
    );
  }
}

/// "Recent Activity" heading with a "See All" link.
class SeeAllTitle extends StatelessWidget {
  const SeeAllTitle(this.text, {super.key, this.onSeeAll});

  final String text;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) => SimpleSectionTitle(
    text,
    trailing: onSeeAll == null
        ? null
        : TextButton(
            onPressed: onSeeAll,
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('See All'),
                SizedBox(width: 4),
                Icon(Icons.arrow_forward_rounded, size: 16),
              ],
            ),
          ),
  );
}

class StatCard extends StatelessWidget {
  const StatCard(
    this.stat, {
    super.key,
    this.color = AppColors.primary,
    this.background = AppColors.tonal,
    this.tintValue = true,
    this.onTap,
  });

  final Stat stat;
  final Color color;
  final Color background;
  final bool tintValue;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SimpleCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          IconTile(stat.icon, size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stat.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.titleLarge,
                ),
                Text(
                  stat.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodySmall?.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Counts per status, as simple horizontal bars.
class BreakdownCard extends StatelessWidget {
  const BreakdownCard({super.key, required this.title, required this.counts});

  final String title;
  final Map<String, int> counts;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final total = counts.values.fold<int>(0, (a, b) => a + b);
    final entries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return SimpleCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: t.titleSmall),
          const SizedBox(height: 12),
          if (total == 0)
            Text('Nothing to show yet.', style: t.bodySmall)
          else
            for (final e in entries) ...[
              Row(
                children: [
                  Expanded(child: Text(Fmt.label(e.key), style: t.bodySmall)),
                  Text('${e.value}', style: t.labelLarge),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: e.value / total,
                  minHeight: 6,
                  color: AppColors.status(e.key),
                  backgroundColor: AppColors.fieldFill,
                ),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class DashboardView extends StatelessWidget {
  const DashboardView({
    super.key,
    required this.load,
    required this.chip,
    required this.title,
    this.banner = 'Compassionate\nCare Always',
    this.bannerAction,
    this.onBannerAction,
  });

  final Future<DashboardData> Function() load;
  final String chip;
  final String title;

  /// Text of the teal banner under the greeting.
  final String banner;

  /// Label and action of the white button on the banner.
  final String? bannerAction;
  final void Function(BuildContext context)? onBannerAction;

  @override
  Widget build(BuildContext context) {
    final name = AppScope.of(context).session.user?.displayName ?? '';
    return AsyncView<DashboardData>(
      load: load,
      builder: (context, data, reload) {
        final highlight = data.highlight;
        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
            children: [
              HeroCard(
                chip: chip,
                title: title,
                message: name.isEmpty ? 'Welcome' : 'Hello, $name',
              ),
              if (data.layout != null) ...[
                const SizedBox(height: 16),
                ...data.layout!,
              ] else ...[
                const SizedBox(height: 16),
                HeroBanner(
                  banner,
                  action: bannerAction,
                  onAction: onBannerAction == null
                      ? null
                      : () => onBannerAction!(context),
                ),
                ...data.top,
                if (highlight != null) ...[
                  const SizedBox(height: 16),
                  SimpleCard(
                    color: AppColors.tonal,
                    onTap: highlight.path == null
                        ? null
                        : () => goTo(context, highlight.path!),
                    child: Row(
                      children: [
                        Icon(highlight.icon, color: AppColors.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                highlight.label,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              Text(
                                highlight.value,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        if (highlight.path != null)
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textMuted,
                          ),
                      ],
                    ),
                  ),
                ],
                if (data.extra.isNotEmpty) const SizedBox(height: 8),
                ...data.extra,
                if (data.stats.isNotEmpty) ...[
                  const SimpleSectionTitle('Overview'),
                  LayoutBuilder(
                    builder: (context, c) {
                      final columns = c.maxWidth > 600 ? 4 : 2;
                      const gap = 10.0;
                      final width =
                          (c.maxWidth - gap * (columns - 1)) / columns;
                      return Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          for (final s in data.stats)
                            SizedBox(
                              width: width,
                              child: StatCard(
                                s,
                                onTap: s.path == null
                                    ? null
                                    : () => goTo(context, s.path!),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
                for (final b in data.breakdowns) ...[
                  const SizedBox(height: 16),
                  b,
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Profile
// ---------------------------------------------------------------------------

/// White card with the photo (or initials), name, role and a status chip.
class ProfileHeaderCard extends StatelessWidget {
  const ProfileHeaderCard({
    super.key,
    required this.name,
    required this.role,
    this.photo,
    this.chip,
  });

  final String name;
  final String role;

  /// Network image of the profile photo, when there is one.
  final ImageProvider? photo;
  final Widget? chip;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final initials = parts
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join()
        .padRight(1, '?');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: const BoxDecoration(
              color: AppColors.tonal,
              shape: BoxShape.circle,
            ),
            child: CircleAvatar(
              radius: 34,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              // The photo covers the initials; if it fails to load the
              // initials stay visible.
              foregroundImage: photo,
              onForegroundImageError: photo == null ? null : (_, __) {},
              child: Text(
                initials,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  role,
                  style: t.bodyMedium?.copyWith(color: AppColors.textMuted),
                ),
                if (chip != null) ...[const SizedBox(height: 8), chip!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One row of [ProfileMenu].
class ProfileMenuItem {
  const ProfileMenuItem(
    this.icon,
    this.label,
    this.onTap, {
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// Red row without a chevron, for Logout.
  final bool danger;
}

/// White card with menu rows: icon, label and a chevron.
class ProfileMenu extends StatelessWidget {
  const ProfileMenu(this.items, {super.key});

  final List<ProfileMenuItem> items;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(indent: 56, height: 1),
            InkWell(
              onTap: items[i].onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 15,
                ),
                child: Row(
                  children: [
                    Icon(
                      items[i].icon,
                      size: 24,
                      color: items[i].danger
                          ? AppColors.danger
                          : AppColors.primaryDeep,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        items[i].label,
                        style: t.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: items[i].danger
                              ? AppColors.danger
                              : AppColors.text,
                        ),
                      ),
                    ),
                    if (!items[i].danger)
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textMuted,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
