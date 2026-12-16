// "Fresh Teal" design used by every role.
//
// Home: wave header with the logo, greeting card with a role chip, teal
// hero banner, 2x2 grid of action tiles and a bottom navigation bar.
// Other pages: plain white app bar and flat cards with a thin border.
// All colours come from AppColors. The older "admin" and
// "caretaker" designs are kept in the project but are no longer shown
// (see the dispatchers in widgets/cards and widgets/navigation).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../cards/dashboard_view.dart' show DashboardData;
import '../cards/stat_card.dart' show Stat;
import '../common/app_scope.dart';
import '../common/async_view.dart';
import '../common/teal_wave.dart';
import '../dialogs/logout.dart';
import '../navigation/nav_item.dart';

const String _logout = 'logout';

// ---------------------------------------------------------------------------
// Building blocks
// ---------------------------------------------------------------------------

/// Flat white card with a thin border.
class SimpleCard extends StatelessWidget {
  const SimpleCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.color = AppColors.surface,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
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
            child: Text(text,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
          ),
          if (trailing != null) trailing!,
        ],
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
      ..showSnackBar(const SnackBar(
        content: Text('Press back again to exit'),
        duration: Duration(seconds: 2),
      ));
  }

  Future<void> _menu() async {
    final choice = await showQuickAccess(context, widget.title, widget.items,
        selectedPath: widget.selected.path);
    if (choice == null || !mounted) return;
    if (choice == _logout) {
      await confirmLogout(context);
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
    final textTheme = Theme.of(context).textTheme;

    return PopScope(
      canPop: !isHome,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && isHome) _confirmExit();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          systemOverlayStyle: SystemUiOverlayStyle.light,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
          ),
          centerTitle: !isHome,
          leading: isHome
              ? IconButton(
                  tooltip: 'Menu',
                  icon: const Icon(Icons.menu_rounded),
                  onPressed: _menu,
                )
              : IconButton(
                  tooltip: 'Back',
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: _back,
                ),
          titleSpacing: isHome ? 0 : null,
          titleTextStyle: textTheme.titleLarge
              ?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
          title: isHome
              ? const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    LogoCircle(size: 32),
                    SizedBox(width: 8),
                    Text('CareTaker'),
                  ],
                )
              : Text(selected.label,
                  maxLines: 1, overflow: TextOverflow.ellipsis),
          actions: [
            if (!isHome)
              IconButton(
                tooltip: 'Menu',
                icon: const Icon(Icons.menu_rounded),
                onPressed: _menu,
              ),
            if (has.contains('/notifications') && isHome)
              IconButton(
                tooltip: 'Notifications',
                icon: const Icon(Icons.notifications_none_rounded),
                onPressed: () => goTo(context, '/notifications'),
              ),
            const SizedBox(width: 4),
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
              selectedIcon: Icon(t.selectedIcon ?? t.icon,
                  color: noneSelected
                      ? AppColors.textMuted
                      : AppColors.primary),
              label: t.tabLabel ?? t.label,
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
    barrierLabel: 'Close menu',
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
      position: Tween(begin: const Offset(-1, 0), end: Offset.zero).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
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
    Widget tile(IconData icon, String label, String path,
        {Color? color, bool selected = false}) {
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
                  Icon(icon,
                      size: 22,
                      color: color ??
                          (selected ? AppColors.primary : AppColors.primaryDeep)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(label,
                        style: t.bodyLarge?.copyWith(
                            color: color ?? AppColors.text,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500)),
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
      elevation: 8,
      child: SizedBox(
        width: width > 320 ? 320 : width,
        height: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TealWave(
              height: top + 120,
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, top + 16, 20, 0),
                child: const Align(
                  alignment: Alignment.topLeft,
                  child: Row(
                    children: [
                      LogoCircle(size: 48),
                      SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('CareTaker',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700)),
                          Text('Care Today... Better Tomorrow',
                              style: TextStyle(
                                  color: Color(0xE6FFFFFF), fontSize: 11)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.tonal,
                    foregroundColor: AppColors.primary,
                    child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.titleMedium),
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
                  for (final item in items)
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
            tile(Icons.logout_rounded, 'Logout', _logout,
                color: AppColors.danger),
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
              Text('$message \u{1F44B}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(title.replaceAll('\n', ' '),
                  style: t.bodyMedium?.copyWith(color: AppColors.textMuted)),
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
          child: Text(chip,
              style: t.labelSmall?.copyWith(color: AppColors.primaryDark)),
        ),
      ],
    );
  }
}

/// Teal banner below the greeting, with an optional white action button
/// and a care illustration on the right.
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
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryLight, AppColors.primary],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppColors.heroShadow,
      ),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            bottom: -36,
            child: Container(
              width: 150,
              height: 150,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0x22FFFFFF),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 14, 18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(text,
                          style: t.titleMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              height: 1.35)),
                      if (action != null) ...[
                        const SizedBox(height: 14),
                        Material(
                          color: Colors.white,
                          shape: const StadiumBorder(),
                          child: InkWell(
                            customBorder: const StadiumBorder(),
                            onTap: onAction,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(action!,
                                      style: t.labelLarge?.copyWith(
                                          color: AppColors.primaryDeep)),
                                  const SizedBox(width: 6),
                                  const Icon(Icons.arrow_forward_rounded,
                                      size: 16, color: AppColors.primaryDeep),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 92,
                  height: 92,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0x33FFFFFF),
                  ),
                  child: const Icon(Icons.elderly_rounded,
                      color: Colors.white, size: 58),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One tile of [QuickActionGrid].
class QuickAction {
  const QuickAction(this.icon, this.label, this.onTap);

  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

/// Grid of white action tiles (three per row) on the home pages.
class QuickActionGrid extends StatelessWidget {
  const QuickActionGrid(this.actions, {super.key});

  final List<QuickAction> actions;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: LayoutBuilder(builder: (context, c) {
        const gap = 10.0;
        final columns = c.maxWidth > 600 ? 6 : 3;
        final width = (c.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final a in actions)
              SizedBox(
                width: width,
                child: Material(
                  color: AppColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: a.onTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 14),
                      child: Column(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppColors.tonal,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(a.icon,
                                color: AppColors.primary, size: 24),
                          ),
                          const SizedBox(height: 8),
                          Text(a.label,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.labelMedium?.copyWith(
                                  color: AppColors.text,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      }),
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
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleSmall),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodySmall),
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
                style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact),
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
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(stat.icon, size: 20, color: AppColors.primary),
          const SizedBox(height: 12),
          Text(stat.value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(stat.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.bodySmall),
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
                  message: name.isEmpty ? 'Welcome' : 'Hello, $name'),
              const SizedBox(height: 14),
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
                            Text(highlight.label,
                                style: Theme.of(context).textTheme.titleSmall),
                            Text(highlight.value,
                                style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                      if (highlight.path != null)
                        const Icon(Icons.chevron_right_rounded,
                            color: AppColors.textMuted),
                    ],
                  ),
                ),
              ],
              if (data.extra.isNotEmpty) const SizedBox(height: 8),
              ...data.extra,
              if (data.stats.isNotEmpty) ...[
                const SimpleSectionTitle('Overview'),
                LayoutBuilder(builder: (context, c) {
                  final columns = c.maxWidth > 600 ? 4 : 2;
                  const gap = 10.0;
                  final width = (c.maxWidth - gap * (columns - 1)) / columns;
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
                }),
              ],
              for (final b in data.breakdowns) ...[
                const SizedBox(height: 16),
                b,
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
    final initials =
        parts.take(2).map((p) => p[0].toUpperCase()).join().padRight(1, '?');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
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
              backgroundImage: photo,
              child: photo == null
                  ? Text(initials,
                      style: const TextStyle(
                          fontSize: 24, fontWeight: FontWeight.w700))
                  : null,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style:
                        t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(role,
                    style: t.bodyMedium?.copyWith(color: AppColors.textMuted)),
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
  const ProfileMenuItem(this.icon, this.label, this.onTap,
      {this.danger = false});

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
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                child: Row(
                  children: [
                    Icon(items[i].icon,
                        size: 24,
                        color: items[i].danger
                            ? AppColors.danger
                            : AppColors.primaryDeep),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(items[i].label,
                          style: t.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: items[i].danger
                                  ? AppColors.danger
                                  : AppColors.text)),
                    ),
                    if (!items[i].danger)
                      const Icon(Icons.chevron_right_rounded,
                          color: AppColors.textMuted),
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
