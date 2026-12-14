import 'package:flutter/widgets.dart';

import '../../providers/session_provider.dart';
import '../../services/app_services.dart';

/// Gives every screen access to the services and the session.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.services,
    required this.session,
    required super.child,
  });

  final AppServices services;
  final SessionController session;

  static AppScope of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      services != oldWidget.services || session != oldWidget.session;
}
