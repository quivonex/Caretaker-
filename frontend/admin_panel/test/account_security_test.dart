// Password reset, password change and logout against a fake server.
import 'dart:convert';
import 'dart:typed_data';

import 'package:caretaker_admin_panel/api/api_endpoints.dart';
import 'package:caretaker_admin_panel/api/api_exception.dart';
import 'package:caretaker_admin_panel/api/api_service.dart';
import 'package:caretaker_admin_panel/models/request/auth_requests.dart';
import 'package:caretaker_admin_panel/services/auth_service.dart';
import 'package:caretaker_admin_panel/storage/local_storage.dart';
import 'package:caretaker_admin_panel/storage/token_storage.dart';
import 'package:caretaker_admin_panel/storage/user_storage.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeServer implements HttpClientAdapter {
  FakeServer(this.answer);

  final (int, Map<String, dynamic>) Function(RequestOptions) answer;
  final List<RequestOptions> calls = [];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    calls.add(options);
    final (status, body) = answer(options);
    return ResponseBody.fromString(jsonEncode(body), status, headers: {
      'content-type': ['application/json'],
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  (AuthService, TokenStorage, FakeServer) signedIn(
      (int, Map<String, dynamic>) Function(RequestOptions) answer) {
    FlutterSecureStorage.setMockInitialValues(
        {'caretaker.access': 'old-access', 'caretaker.refresh': 'old-refresh'});
    final server = FakeServer(answer);
    final dio =
        Dio(BaseOptions(baseUrl: 'http://test', validateStatus: (_) => true))
          ..httpClientAdapter = server;
    final local = LocalStorage();
    final tokens = TokenStorage(local);
    final api = ApiService(tokenStore: tokens, dio: dio);
    return (AuthService(api, tokens, UserStorage(local)), tokens, server);
  }

  test('the reset token of verify-otp is sent with the new password', () async {
    final (auth, _, server) = signedIn((request) => (
          200,
          request.path.endsWith('/verify-otp/')
              ? {'success': true, 'message': 'OK', 'data': {'reset_token': 'proof'}}
              : {'success': true, 'message': 'Saved'}
        ));
    final verified = await auth.verifyOtp(const VerifyOtpRequest(
        email: 'a@b.com', otp: '123456', purpose: 'PASSWORD_RESET'));
    expect(verified.resetToken, 'proof');
    await auth.resetPassword(ResetPasswordRequest(
        email: 'a@b.com',
        newPassword: 'New-pass-1',
        confirmPassword: 'New-pass-1',
        resetToken: verified.resetToken));
    expect(server.calls.last.path, endsWith('/reset-password/'));
    expect((server.calls.last.data as Map)['reset_token'], 'proof');
  });

  test('email verification has no reset token', () async {
    final (auth, _, _) = signedIn((_) => (
          200,
          {'success': true, 'message': 'Email verified.', 'data': {'email': 'a@b.com'}}
        ));
    final verified = await auth.verifyOtp(const VerifyOtpRequest(
        email: 'a@b.com', otp: '123456', purpose: 'EMAIL_VERIFICATION'));
    expect(verified.message, 'Email verified.');
    expect(verified.resetToken, isEmpty);
  });

  test('this device stays signed in after a password change', () async {
    final (auth, tokens, _) = signedIn((_) => (
          200,
          {
            'success': true,
            'message': 'Changed',
            'data': {
              'tokens': {'access': 'new-access', 'refresh': 'new-refresh'}
            }
          }
        ));
    await auth.changePassword(const ChangePasswordRequest(
        oldPassword: 'a', newPassword: 'b', confirmPassword: 'b'));
    expect(await tokens.readAccess(), 'new-access');
    expect(await tokens.readRefresh(), 'new-refresh');
  });

  test('logout ends the session on the server and on the device', () async {
    final (auth, tokens, server) =
        signedIn((_) => (200, {'success': true, 'message': 'Bye'}));
    await auth.logout();
    expect(server.calls.single.path, endsWith('/accounts/logout/'));
    expect((server.calls.single.data as Map)['refresh'], 'old-refresh');
    expect(await tokens.readAccess(), isNull);
    expect(await tokens.readRefresh(), isNull);
  });

  test('logout works on the device when the server has an error', () async {
    final (auth, tokens, _) =
        signedIn((_) => (500, {'success': false, 'message': 'Down'}));
    await auth.logout();
    expect(await tokens.readRefresh(), isNull);
  });

  group('expired login', () {
    late TokenStorage tokens;

    ApiService api((int, Map<String, dynamic>) Function(RequestOptions) answer) {
      final (_, store, server) = signedIn(answer);
      tokens = store;
      return ApiService(
          tokenStore: store,
          dio: Dio(
              BaseOptions(baseUrl: 'http://test', validateStatus: (_) => true))
            ..httpClientAdapter = server);
    }

    const expired = (401, {'detail': 'expired'});

    test('another tab renewed it at the same moment: stays signed in',
        () async {
      final service = api((request) {
        if (request.path.endsWith('/refresh/')) {
          // The other tab was first, and saves its tokens a moment later.
          Future<void>.delayed(const Duration(milliseconds: 300),
              () => tokens.save(access: 'tab-access', refresh: 'tab-refresh'));
          return expired;
        }
        return request.headers['Authorization'] == 'Bearer tab-access'
            ? (200, {'success': true})
            : expired;
      });
      var signedOut = false;
      service.onSessionExpired = () => signedOut = true;
      await service.call(Endpoints.accountsProfile);
      expect(signedOut, isFalse);
      expect(await tokens.readRefresh(), 'tab-refresh');
    });

    test('nobody renewed it: signed out', () async {
      final service = api((_) => expired);
      var signedOut = false;
      service.onSessionExpired = () => signedOut = true;
      await expectLater(service.call(Endpoints.accountsProfile),
          throwsA(isA<ApiException>()));
      expect(signedOut, isTrue);
      expect(await tokens.readRefresh(), isNull);
    });
  });
}
