import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import '../../l10n/tr_text.dart';
import '../../utils/constants.dart';
import '../common/app_scope.dart';
import '../app_bars/page_header.dart';
import '../dialogs/app_form_caretaker.dart' show CaretakerProfileColors;
import '../dialogs/logout.dart';
import '../tables/inbox_widgets_admin.dart' show InboxUnreadChanged;
import 'bottom_bar.dart';
import 'bottom_bar_caretaker.dart' as caretaker;
import 'nav_item.dart';
import 'quick_access.dart';

/// Frame of every section: brand app bar and floating bottom navigation.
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
  Timer? _notificationTimer;
  bool _hasUnread = false;
  bool _loadingUnread = false;
  bool _openingNotifications = false;

  bool get _caretakerNotifications =>
      AppScope.of(context).session.role == Roles.caretaker &&
          widget.items.any((item) => item.path == '/notifications');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_caretakerNotifications && _notificationTimer == null) {
      unawaited(_refreshUnread());
      _notificationTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        if (mounted && ModalRoute.of(context)?.isCurrent == true) {
          unawaited(_refreshUnread());
        }
      });
    }
  }

  Future<void> _refreshUnread() async {
    if (!mounted || _loadingUnread || !_caretakerNotifications) return;
    _loadingUnread = true;
    try {
      final unread = await AppScope.of(context).services.notifications.unread();
      if (mounted && _hasUnread != unread.isNotEmpty) {
        setState(() => _hasUnread = unread.isNotEmpty);
      }
    } catch (_) {
      // Keep the last known badge state if the request fails.
    } finally {
      _loadingUnread = false;
    }
  }

  Future<void> _openNotifications() async {
    if (_openingNotifications || widget.selected.path == '/notifications')
      return;
    setState(() => _openingNotifications = true);
    try {
      await _openSection('/notifications');
    } finally {
      if (mounted) {
        setState(() => _openingNotifications = false);
        await _refreshUnread();
      }
    }
  }

  @override
  void dispose() {
    _notificationTimer?.cancel();
    super.dispose();
  }

  /// On the home page back must be pressed twice to leave the app.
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
        SnackBar(
          content: const Text(
            'Press back again to exit',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontSize: 14),
          ),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF303030),
          elevation: 2,
          width: 240,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
        ),
      );
  }

  Future<void> _quickAccess() async {
    final choice = await showQuickAccess(
      context,
      widget.title,
      widget.items,
      selectedPath: widget.selected.path,
    );

    if (!mounted || choice == null) return;

    if (choice == quickAccessLogout) {
      await confirmLogout(
        context,
        profileStyle: widget.selected.path == '/profile',
      );
      return;
    }

    if (choice == widget.selected.path) return;

    if (widget.items.any((item) => item.path == choice && item.primary)) {
      switchTab(context, choice);
    } else {
      unawaited(_openSection(choice));
    }
  }

  /// Keep the dashboard below a top-level caretaker section.
  Future<void> _openSection(String path) =>
      Navigator.of(context).pushNamedAndRemoveUntil<void>(
        path,
            (route) => route.settings.name == '/',
      );

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final tabs = widget.items.where((i) => i.primary).toList();
    final tabIndex = tabs.indexWhere((i) => i.path == selected.path);
    final isHome = selected.path == '/';
    final isFirstRoute = ModalRoute.of(context)?.isFirst ?? true;
    final isProfile = selected.path == '/profile';
    final has = widget.items.map((i) => i.path).toSet();
    // Pages outside the bottom bar keep "Home" highlighted.
    final navIndex = tabIndex >= 0 ? tabIndex : 0;

    void selectTab(int index) {
      if (index != tabIndex) switchTab(context, tabs[index].path);
    }

    return PopScope(
      canPop: !isHome && !isFirstRoute,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;

        if (isHome) {
          _confirmExit();
        } else if (isFirstRoute) {
          switchTab(context, '/');
        }
      },
      child: Scaffold(
        backgroundColor: isProfile ? CaretakerProfileColors.background : null,
        appBar: CompactPageHeader(
          isHome
              ? 'My Dashboard'
              : isProfile
              ? 'My Profile'
              : selected.label,
          appTitle: widget.title,
          icon: Icons.menu_rounded,
          showBack: !isHome,
          dashboardStyle: isHome,
          onMenu: _quickAccess,
          onNotifications: has.contains('/notifications')
              ? () => unawaited(_openNotifications())
              : null,
          hasUnread: _hasUnread,
          notificationsSelected:
          _openingNotifications || selected.path == '/notifications',
          showProfile: has.contains('/profile'),
          profileSelected: isProfile,
          onProfile: isProfile ? null : () => switchTab(context, '/profile'),
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: NotificationListener<InboxUnreadChanged>(
            onNotification: (notification) {
              final hasUnread = notification.count > 0;
              if (_hasUnread != hasUnread) {
                setState(() => _hasUnread = hasUnread);
              }
              return true;
            },
            child: KeyedSubtree(
              key: ValueKey<String>(selected.path),
              child: Builder(builder: selected.builder),
            ),
          ),
        ),
        bottomNavigationBar: isProfile
            ? caretaker.BottomBar(
          tabs: tabs,
          selectedIndex: navIndex,
          onSelected: selectTab,
          profileStyle: true,
        )
            : BottomBar(
          tabs: tabs,
          selectedIndex: navIndex,
          onSelected: selectTab,
        ),
      ),
    );
  }
}
