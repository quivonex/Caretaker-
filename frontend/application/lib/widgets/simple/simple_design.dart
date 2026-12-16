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
import '../common/brand_mark.dart' show kAppLogo;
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
        appBar: isHome
            ? WaveHeader(
                onMenu: _menu,
                onNotifications: has.contains('/notifications')
                    ? () => goTo(context, '/notifications')
                    : null,
              )
            : AppBar(
          backgroundColor: AppColors.surface,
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
          titleSpacing: 4,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(isHome ? widget.title : selected.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium),
              if (isHome)
                Text('Dashboard',
                    style: textTheme.bodySmall
                        ?.copyWith(color: AppColors.textMuted)),
            ],
          ),
          actions: [
            if (!isHome)
              IconButton(
                tooltip: 'Menu',
                icon: const Icon(Icons.menu_rounded),
                onPressed: _menu,
              ),
            if (has.contains('/notifications'))
              IconButton(
                tooltip: 'Notifications',
                icon: Icon(selected.path == '/notifications'
                    ? Icons.notifications_rounded
                    : Icons.notifications_none_rounded),
                onPressed: selected.path == '/notifications'
                    ? null
                    : () => goTo(context, '/notifications'),
              ),
            const SizedBox(width: 4),
          ],
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1),
          ),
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

/// Menu with every section of the role, plus log out.
Future<String?> showQuickAccess(
  BuildContext context,
  String title,
  List<NavItem> items, {
  String? selectedPath,
}) {
  final user = AppScope.of(context).session.user;
  return showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheet) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.92,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.tonal,
              foregroundColor: AppColors.primary,
              child: Text(
                (user?.displayName.isNotEmpty ?? false)
                    ? user!.displayName[0].toUpperCase()
                    : '?',
              ),
            ),
            title: Text(user?.displayName ?? title),
            subtitle: Text(user?.email ?? Fmt.label(user?.role)),
          ),
          const Divider(),
          for (final item in items)
            ListTile(
              leading: Icon(item.icon,
                  color: item.path == selectedPath
                      ? AppColors.primary
                      : AppColors.textMuted),
              title: Text(item.label),
              selected: item.path == selectedPath,
              selectedColor: AppColors.primary,
              onTap: () => Navigator.pop(sheet, item.path),
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: AppColors.danger),
            title: const Text('Log out',
                style: TextStyle(color: AppColors.danger)),
            onTap: () => Navigator.pop(sheet, _logout),
          ),
        ],
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Dashboard
// ---------------------------------------------------------------------------

/// White greeting card: "Hello, name", a role chip and a short line.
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
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('$message \u{1F44B}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.tonal,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.tonalBorder),
                ),
                child: Text(chip,
                    style: t.labelSmall?.copyWith(color: AppColors.primaryDark)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(title.replaceAll('\n', ' '),
              style: t.bodyMedium?.copyWith(color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

/// Teal banner below the greeting, with a white outline heart.
class HeroBanner extends StatelessWidget {
  const HeroBanner(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      height: 112,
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
            right: -30,
            top: -40,
            child: Container(
              width: 150,
              height: 150,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0x1AFFFFFF),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(text,
                      style: t.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          height: 1.3)),
                ),
                const Icon(Icons.favorite_border_rounded,
                    color: Colors.white, size: 60),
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

/// The 2x2 grid of light teal action tiles on the home pages.
class QuickActionGrid extends StatelessWidget {
  const QuickActionGrid(this.actions, {super.key});

  final List<QuickAction> actions;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: LayoutBuilder(builder: (context, c) {
        const gap = 12.0;
        final width = (c.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final a in actions)
              SizedBox(
                width: width,
                child: Material(
                  color: AppColors.tonal,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: AppColors.tonalBorder),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: a.onTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 16),
                      child: Column(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(a.icon,
                                color: AppColors.primary, size: 24),
                          ),
                          const SizedBox(height: 10),
                          Text(a.label,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.labelLarge
                                  ?.copyWith(color: AppColors.primaryDeep)),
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

/// Home page header: teal wave on top, the logo and app name below.
class WaveHeader extends StatelessWidget implements PreferredSizeWidget {
  const WaveHeader({super.key, required this.onMenu, this.onNotifications});

  final VoidCallback onMenu;
  final VoidCallback? onNotifications;

  static const double _height = 132;

  @override
  Size get preferredSize => const Size.fromHeight(_height);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: SizedBox(
        height: top + _height,
        child: Stack(
          children: [
            const Positioned.fill(
              child: CustomPaint(painter: _WavePainter()),
            ),
            Positioned(
              top: top + 2,
              left: 4,
              right: 4,
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Menu',
                    color: Colors.white,
                    icon: const Icon(Icons.menu_rounded),
                    onPressed: onMenu,
                  ),
                  const Spacer(),
                  if (onNotifications != null)
                    IconButton(
                      tooltip: 'Notifications',
                      color: Colors.white,
                      icon: const Icon(Icons.notifications_none_rounded),
                      onPressed: onNotifications,
                    ),
                ],
              ),
            ),
            Positioned(
              left: 18,
              right: 18,
              bottom: 8,
              child: Row(
                children: [
                  Image.asset(kAppLogo, width: 52, height: 52),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('CareTaker',
                            style: t.headlineSmall?.copyWith(
                                color: AppColors.primaryDeep,
                                fontWeight: FontWeight.w700)),
                        Text('Care Today... Better Tomorrow',
                            style: t.bodySmall
                                ?.copyWith(color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  const _WavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryLight],
        ).createShader(rect),
    );
    // Soft second wave for depth.
    final back = Path()
      ..moveTo(0, h * 0.50)
      ..cubicTo(w * 0.30, h * 0.30, w * 0.60, h * 0.62, w, h * 0.30)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(back, Paint()..color = const Color(0x55FFFFFF));
    // Light page colour under the logo.
    final front = Path()
      ..moveTo(0, h * 0.58)
      ..cubicTo(w * 0.35, h * 0.40, w * 0.62, h * 0.74, w, h * 0.42)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(front, Paint()..color = AppColors.background);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
  });

  final Future<DashboardData> Function() load;
  final String chip;
  final String title;

  /// Text of the teal banner under the greeting.
  final String banner;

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
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              HeroCard(
                  chip: chip,
                  title: title,
                  message: name.isEmpty ? 'Welcome' : 'Hello, $name'),
              const SizedBox(height: 14),
              HeroBanner(banner),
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
              if (data.extra.isNotEmpty) const SizedBox(height: 8),
              ...data.extra,
            ],
          ),
        );
      },
    );
  }
}
