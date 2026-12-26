import 'dart:async';

import 'package:flutter/foundation.dart';

import '../api/api_exception.dart';
import '../models/request/auth_requests.dart';
import '../models/user_model.dart';
import '../services/app_services.dart';
import '../services/push_service.dart';

enum SessionStatus { loading, signedOut, signedIn }

/// Authentication state of the app.
class SessionController extends ChangeNotifier {
  SessionController(this.services, this.allowedRoles) {
    services.api.onSessionExpired = _expired;
  }

  final AppServices services;

  /// Roles that may use this application.
  final Set<String> allowedRoles;

  SessionStatus status = SessionStatus.loading;
  UserModel? user;

  /// A message shown on the login screen (e.g. session expired).
  String? notice;

  String get role => user?.role ?? '';

  Future<void> restore() async {
    try {
      final restored = await services.auth.restore();
      if (restored != null && allowedRoles.contains(restored.role)) {
        _set(restored);
        unawaited(PushService.register(services));
        return;
      }
      await services.auth.clear();
    } on ApiException catch (error) {
      if (error.statusCode == null) {
        // Offline: open with the cached user, the backend still checks every call.
        final cached = await services.auth.users.read();
        if (cached != null && allowedRoles.contains(cached.role)) {
          _set(cached);
          return;
        }
      }
      notice = error.message;
    } catch (_) {
      notice = 'Could not restore your session. Please sign in.';
    }
    _set(null);
  }

  Future<void> login(String email, String password) async {
    final result = await services.auth
        .login(LoginRequest(email: email, password: password));
    if (!allowedRoles.contains(result.user.role)) {
      throw const ApiException(
          'This account cannot use this application. Please use the correct app for your role.');
    }
    await services.auth.saveSession(result);
    notice = null;
    _set(result.user);
    unawaited(PushService.register(services));
  }

  /// Same as [login] but with an OTP from e-mail.
  Future<void> loginWithOtp(String email, String otp) async {
    final result = await services.auth.loginWithOtp(email, otp);
    if (!allowedRoles.contains(result.user.role)) {
      throw const ApiException(
          'This account cannot use this application. Please use the correct app for your role.');
    }
    await services.auth.saveSession(result);
    notice = null;
    _set(result.user);
    unawaited(PushService.register(services));
  }

  Future<void> logout() async {
    await PushService.unregister(services);
    await services.auth.logout();
    notice = null;
    _set(null);
  }

  Future<void> refreshUser() async {
    final latest = await services.auth.profile();
    _set(latest);
  }

  void _expired() {
    if (status != SessionStatus.signedIn) return;
    services.auth.users.clear();
    notice = 'Your session has expired. Please sign in again.';
    _set(null);
  }

  void _set(UserModel? value) {
    user = value;
    status = value == null ? SessionStatus.signedOut : SessionStatus.signedIn;
    notifyListeners();
  }
}
