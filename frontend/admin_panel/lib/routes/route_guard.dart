import 'package:flutter/material.dart';

import '../providers/session_provider.dart';
import '../widgets/common/app_scope.dart';
import '../widgets/loaders/state_views.dart';

/// Shows [builder] only to signed in users; otherwise the login screen.
class RouteGuard extends StatelessWidget {
  const RouteGuard({super.key, required this.builder, required this.login});

  final Widget Function(BuildContext context, String role) builder;
  final WidgetBuilder login;

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context).session;
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        switch (session.status) {
          case SessionStatus.loading:
            return const Scaffold(body: LoadingView());
          case SessionStatus.signedOut:
            return login(context);
          case SessionStatus.signedIn:
            return builder(context, session.role);
        }
      },
    );
  }
}
