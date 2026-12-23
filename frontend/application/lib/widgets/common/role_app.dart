import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../../l10n/app_language.dart';
import '../../providers/session_provider.dart';
import '../../routes/route_guard.dart';
import '../../screens/auth/login_screen.dart';
import '../../services/app_services.dart';
import '../../services/push_service.dart';
import '../../utils/app_theme.dart';
import '../loaders/state_views.dart';
import '../navigation/app_shell.dart';
import '../navigation/nav_item.dart';
import 'app_scope.dart';
import 'phone_frame.dart';
import 'splash_gate.dart';

/// MaterialApp with authentication and role based routing.
class RoleApp extends StatefulWidget {
  const RoleApp({
    super.key,
    required this.title,
    required this.navigation,
    this.allowRegistration = false,
  });

  final String title;

  /// Sections per role. A role that is not listed cannot sign in.
  final Map<String, List<NavItem>> navigation;
  final bool allowRegistration;

  @override
  State<RoleApp> createState() => _RoleAppState();
}

class _RoleAppState extends State<RoleApp> {
  final GlobalKey<NavigatorState> _navigator = GlobalKey<NavigatorState>();
  late final AppServices _services = AppServices.create();
  late final SessionController _session =
      SessionController(_services, widget.navigation.keys.toSet());
  SessionStatus _last = SessionStatus.loading;

  @override
  void initState() {
    super.initState();
    PushService.navigator = _navigator;
    appLanguage.addListener(_onLanguage);
    _session.addListener(_onSession);
    _session.restore();
  }

  void _onSession() {
    final signedOut = _last == SessionStatus.signedIn &&
        _session.status == SessionStatus.signedOut;
    _last = _session.status;
    // Close every open screen of the previous user.
    if (signedOut) {
      _navigator.currentState?.pushNamedAndRemoveUntil('/', (_) => false);
    }
  }

  /// Shows every open screen in the new language. The screens keep their
  /// state, so a half filled form is not lost.
  void _onLanguage() {
    void rebuild(Element element) {
      element.markNeedsBuild();
      element.visitChildren(rebuild);
    }

    (context as Element).visitChildren(rebuild);
    setState(() {});
  }

  @override
  void dispose() {
    appLanguage.removeListener(_onLanguage);
    _session.removeListener(_onSession);
    _session.dispose();
    super.dispose();
  }

  Route<dynamic> _route(RouteSettings settings) {
    final path = settings.name ?? '/';
    Widget page(BuildContext _) => RouteGuard(
        login: (_) =>
            LoginScreen(allowRegistration: widget.allowRegistration),
        builder: (context, role) {
          final items = widget.navigation[role] ?? const <NavItem>[];
          for (final item in items) {
            if (item.path == path) {
              return AppShell(
                  title: widget.title, items: items, selected: item);
            }
          }
          return Scaffold(
            body: MessageView(
              icon: Icons.lock_outline,
              message: 'This page is not available for your account.',
              actionLabel: 'Go to home',
              onAction: () => switchTab(context, '/'),
            ),
          );
        },
      );
    if (settings.arguments == tabSwitch) {
      return PageRouteBuilder<dynamic>(
        settings: settings,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (context, _, __) => page(context),
      );
    }
    return MaterialPageRoute<dynamic>(settings: settings, builder: page);
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      services: _services,
      session: _session,
      child: MaterialApp(
        title: widget.title,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        locale: Locale(appLanguage.value.code),
        supportedLocales: [
          for (final language in AppLanguage.values) Locale(language.code),
        ],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        scrollBehavior: const MaterialScrollBehavior()
            .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
        builder: (context, child) => AppTheme.clampTextScale(
            context, PhoneFrame(child: SplashGate(child: child!))),
        navigatorKey: _navigator,
        scaffoldMessengerKey: PushService.messengerKey,
        onGenerateRoute: _route,
        onGenerateInitialRoutes: (name) =>
            <Route<dynamic>>[_route(RouteSettings(name: name))],
      ),
    );
  }
}
