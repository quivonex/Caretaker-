import 'dart:ui';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../common/app_scope.dart';
import '../app_bars/page_header.dart';
import '../dialogs/logout.dart';
import 'bottom_bar.dart';
import 'nav_item.dart';
import 'quick_access.dart';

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
  Future<bool>? _unreadOnDashboard;

  bool get _isCaretakerAdminHome =>
      widget.selected.path == '/' &&
          context.getInheritedWidgetOfExactType<AppScope>()?.session.role ==
              Roles.caretakerAdmin;

  bool get _showsDashboardNotifications =>
      _isCaretakerAdminHome &&
          widget.items.any((item) => item.path == '/notifications');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_showsDashboardNotifications) {
      _unreadOnDashboard ??= _loadDashboardUnread();
    }
  }

  @override
  void didUpdateWidget(covariant AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_showsDashboardNotifications) {
      _unreadOnDashboard = null;
    } else {
      _unreadOnDashboard ??= _loadDashboardUnread();
    }
  }

  Future<bool> _loadDashboardUnread() async {
    final notifications = await AppScope.of(context).services.notifications.unread();
    return notifications.isNotEmpty;
  }

  Future<void> _openDashboardNotifications() async {
    await goTo(context, '/notifications');
    if (mounted && _showsDashboardNotifications) {
      setState(() => _unreadOnDashboard = _loadDashboardUnread());
    }
  }

// =====================================================
// EXIT APPLICATION
// =====================================================

  void _confirmExit() {
    final now = DateTime.now();
    final previous = _lastBack;

    if (previous != null &&
        now.difference(previous) <
            const Duration(seconds: 2)) {
      SystemNavigator.pop();
      return;
    }

    _lastBack = now;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text(
            'Press back again to exit',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
            ),
          ),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF303030),
          elevation: 2,
          width: 240,
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
        ),
      );
  }

// =====================================================
// QUICK ACCESS DRAWER
// =====================================================

  Future<void> _quickAccess() async {
    final choice = await showQuickAccess(
      context,
      widget.title,
      widget.items,
    );

    if (choice == null || !mounted) return;

    if (choice == quickAccessLogout) {
      await confirmLogout(context);
    } else if (choice != widget.selected.path) {
      if (widget.items.any(
            (i) => i.path == choice && i.primary,
      )) {
        switchTab(context, choice);
      } else {
        goTo(context, choice);
      }
    }
  }

// =====================================================
// BACK NAVIGATION
// =====================================================

  void _back() {
    final navigator = Navigator.of(context);

    if (navigator.canPop()) {
      navigator.pop();
    } else {
      switchTab(context, '/');
    }
  }

// =====================================================
// NEW SOFT LAVENDER ANGLE BACK BUTTON
// =====================================================


  Widget _backButton({
    required bool compact,
    required bool veryCompact,
  }) {
    return Tooltip(
      message: tr('Back'),
      child: Material(
        color: const Color(0xFFCEDFDD),

// Asymmetric rounded background
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(18),
          bottomLeft: Radius.circular(18),
          topRight: Radius.circular(6),
          bottomRight: Radius.circular(6),
        ),

        clipBehavior: Clip.antiAlias,

        child: InkWell(
          onTap: _back,

          splashColor:
          AppColors.primary.withValues(alpha: 0.12),

          highlightColor:
          AppColors.primary.withValues(alpha: 0.06),

          child: SizedBox(
            width: veryCompact
                ? 25
                : compact
                ? 29
                : 32,

            height: veryCompact ? 32 : 38,

            child: Icon(
              Icons.chevron_left_rounded,
              color: AppColors.primary,
              size: veryCompact ? 25 : 30,
            ),
          ),
        ),
      ),
    );
  }


// =====================================================
// RESPONSIVE DASHBOARD TITLE
// =====================================================

  Widget _homeTitle({
    required bool compact,
    required bool referenceHome,
  }) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.title,
            maxLines: 1,
            style: TextStyle(
              color: referenceHome ? const Color(0xFF34766F) : AppColors.primary,
              fontSize: referenceHome
                  ? (compact ? 12.0 : 13.0)
                  : (compact ? 11.0 : 12.0),
              height: referenceHome ? 1.08 : null,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: referenceHome && compact ? 3 : 4),
          Text(
            'My Dashboard',
            maxLines: 1,
            style: TextStyle(
              color: referenceHome ? const Color(0xFF1E3935) : AppColors.text,
              fontSize: referenceHome
                  ? (compact ? 17.0 : 20.0)
                  : (compact ? 15.0 : 18.0),
              height: referenceHome ? 1.10 : null,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
        ],
      ),
    );
  }

// =====================================================
// PREMIUM HEADER BUTTON
// =====================================================

  Widget _headerAction({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    bool selected = false,
    bool filled = false,
    double size = 42,
    List<Color>? referenceColors,
    bool showUnread = false,
  }) {
    final useGradient = selected || filled;

    return Tooltip(
      message: tr(tooltip),
      child: Container(
        width: size,
        height: size,

        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: referenceColors ?? (useGradient
                ? const [
              Color(0xFF377D75),
              Color(0xFF2A6760),
              Color(0xFF22413E),
            ]
                : const [
              Colors.white,
              Color(0xFFE2EDEC),
            ]),
          ),

          borderRadius: BorderRadius.circular(14),

          border: Border.all(
            color: referenceColors != null && filled
                ? referenceColors.first
                : Colors.white.withValues(alpha: 0.9),
            width: 1,
          ),

          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(
                alpha: useGradient ? 0.32 : 0.18,
              ),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),

        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: Icon(
                    icon,
                    size: size * 0.56,
                    color: useGradient
                        ? Colors.white
                        : referenceColors != null
                        ? const Color(0xFF397069)
                        : AppColors.primaryDark,
                  ),
                ),
                if (showUnread)
                  Positioned(
                    right: 4,
                    top: 4,
                    child: FutureBuilder<bool>(
                      future: _unreadOnDashboard,
                      builder: (context, snapshot) {
                        if (snapshot.data != true) return const SizedBox.shrink();
                        return Semantics(
                          label: tr('Unread notifications'),
                          child: DecoratedBox(
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [Color(0xFFBDAA6D), Color(0xFFAD8555)],
                              ),
                            ),
                            child: SizedBox.square(dimension: size * 0.20),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

// =====================================================
// RESPONSIVE PREMIUM GLASS APP BAR
// =====================================================

  Widget _premiumAppBar({
    required BuildContext context,
    required NavItem selected,
    required List<NavItem> tabs,
    required Set<String> has,
    required bool isHome,
  }) {
    final referenceHome = isHome && _isCaretakerAdminHome;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          8, 6, 8, 6,
        ),

        child: Container(
          padding: const EdgeInsets.only(bottom: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              colors: referenceHome
                  ? const [Color(0xFF358077), Color(0xFF37877D)]
                  : const [Color(0xFF275852), Color(0xFF37867D)],
            ),

            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(
                  alpha: 0.35,
                ),
                blurRadius: 18,
                spreadRadius: 1,
                offset: const Offset(0, 6),
              ),
            ],
          ),

          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),

            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: 12,
                sigmaY: 12,
              ),

              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 8,
                ),

                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: referenceHome
                        ? const [Color(0xFFFEFEFE), Color(0xFFEAF4F3), Color(0xFFBEDCD8)]
                        : const [Colors.white, Color(0xFFE8F2F1), Color(0xFFB6D4D0)],
                  ),

                  borderRadius: BorderRadius.circular(24),

                  border: Border.all(
                    color: Colors.white,
                    width: 2,
                  ),
                ),

                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final compact =
                        constraints.maxWidth < 360;

                    final veryCompact =
                        constraints.maxWidth < 300;

                    final double buttonSize = veryCompact
                        ? 32
                        : compact
                        ? 38
                        : 42;

                    final double gap = veryCompact
                        ? 4
                        : compact
                        ? 5
                        : 7;

// Smaller action buttons on inner
// pages to provide room for back navigation.

                    final double actionSize = referenceHome
                        ? (constraints.maxWidth * 0.096).clamp(30.0, 46.0).toDouble()
                        : isHome
                        ? buttonSize
                        : veryCompact
                        ? 28
                        : compact
                        ? 32
                        : 38;

                    return Row(
                      crossAxisAlignment:
                      CrossAxisAlignment.center,
                      children: [

// NEW ANGLE BACK BUTTON
// Only visible on inner pages.

                        if (!isHome) ...[
                          _backButton(
                            compact: compact,
                            veryCompact: veryCompact,
                          ),

                          const SizedBox(width: 4),
                        ],

// Quick access drawer button matches the profile button.
                        _headerAction(
                          tooltip: 'Quick Access',
                          icon: Icons.menu_rounded,
                          filled: true,
                          referenceColors: referenceHome
                              ? const [Color(0xFF39857C), Color(0xFF29615A), Color(0xFF1E3C38)]
                              : null,
                          size: actionSize,
                          onTap: _quickAccess,
                        ),

                        SizedBox(width: gap + 2),

// PAGE TITLE

                        Expanded(
                          child: isHome
                              ? _homeTitle(
                            compact: compact,
                            referenceHome: referenceHome,
                          )
                              : ClipRect(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment:
                              Alignment.centerLeft,
                              child: PageTitle(
                                title: selected.label,
                                eyebrow: widget.title,
                              ),
                            ),
                          ),
                        ),

                        SizedBox(width: gap),

// NOTIFICATION BUTTON

                        if (has.contains('/notifications')) ...[
                          _headerAction(
                            tooltip: 'Notifications',
                            selected:
                            selected.path ==
                                '/notifications',
                            icon: selected.path ==
                                '/notifications'
                                ? Icons.notifications_rounded
                                : Icons.notifications_outlined,
                            referenceColors: referenceHome
                                ? const [Color(0xFFFFFFFF), Color(0xFFE8F3F2)]
                                : null,
                            showUnread: referenceHome,
                            size: actionSize,
                            onTap: () {
                              if (referenceHome) {
                                _openDashboardNotifications();
                              } else if (selected.path != '/notifications') {
                                goTo(context, '/notifications');
                              }
                            },
                          ),

                          SizedBox(width: gap),
                        ],

// PROFILE BUTTON

                        _headerAction(
                          tooltip: 'Profile',
                          icon: Icons.person_rounded,
                          filled: true,
                          referenceColors: referenceHome
                              ? const [Color(0xFF3A8B82), Color(0xFF2B6A62), Color(0xFF1F4843)]
                              : null,
                          size: actionSize,
                          onTap: () {
                            if (selected.path == '/profile') {
                              return;
                            }

                            if (tabs.any(
                                  (i) => i.path == '/profile',
                            )) {
                              switchTab(context, '/profile');
                            } else {
                              goTo(context, '/profile');
                            }
                          },
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

// =====================================================
// MAIN BUILD
// =====================================================

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;

    final tabs = widget.items
        .where((i) => i.primary)
        .toList();

    final tabIndex = tabs.indexWhere(
          (i) => i.path == selected.path,
    );

    final isHome = selected.path == '/';

    final has = widget.items
        .map((i) => i.path)
        .toSet();

    final navIndex = tabIndex >= 0 ? tabIndex : 0;

    return PopScope(
      canPop: !isHome,

      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && isHome) {
          _confirmExit();
        }
      },

      child: Scaffold(

// PREMIUM TOP NAVBAR

        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(86),
          child: _premiumAppBar(
            context: context,
            selected: selected,
            tabs: tabs,
            has: has,
            isHome: isHome,
          ),
        ),

// EXISTING PAGE CONTENT

        body: SafeArea(
          top: false,
          bottom: false,
          child: KeyedSubtree(
            key: ValueKey<String>(selected.path),
            child: Builder(
              builder: selected.builder,
            ),
          ),
        ),

// EXISTING FLOATING BUBBLE BOTTOM NAVBAR

        bottomNavigationBar: BottomBar(
          tabs: tabs,
          selectedIndex: navIndex,
          onSelected: (index) {
            if (index != tabIndex) {
              switchTab(
                context,
                tabs[index].path,
              );
            }
          },
        ),
      ),
    );
  }
}
