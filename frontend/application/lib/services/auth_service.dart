import '../api/api_endpoints.dart';
import '../api/api_exception.dart';
import '../api/api_service.dart';
import '../models/request/auth_requests.dart';
import '../models/response/auth_responses.dart';
import '../models/user_model.dart';
import '../storage/token_storage.dart';
import '../storage/user_storage.dart';
import '../utils/json.dart';
import 'base_service.dart';

class AuthService extends BaseService {
  const AuthService(ApiService api, this.tokens, this.users) : super(api);

  final TokenStore tokens;
  final UserStorage users;

  Future<LoginResult> login(LoginRequest request) => fetchOne(
      Endpoints.accountsLogin, LoginResult.fromJson,
      data: request.toJson());

  /// Login with an OTP mailed to [email].
  Future<String> sendLoginOtp(String email) =>
      send(Endpoints.loginSendOtp, <String, dynamic>{'email': email});

  Future<LoginResult> loginWithOtp(String email, String otp) => fetchOne(
      Endpoints.loginVerifyOtp, LoginResult.fromJson,
      data: <String, dynamic>{'email': email, 'otp': otp});

  Future<void> saveSession(LoginResult result) async {
    await tokens.save(access: result.access, refresh: result.refresh);
    await users.save(result.user);
  }

  /// The user of a stored session, verified against the backend.
  Future<UserModel?> restore() async {
    if (await tokens.readRefresh() == null) return null;
    return profile();
  }

  Future<UserModel> profile() async {
    final user =
        await fetchOne(Endpoints.accountsProfile, UserModel.fromJson);
    await users.save(user);
    return user;
  }

  /// Ends the session on the server too. Without a connection the user is
  /// still signed out on this device.
  Future<void> logout() async {
    final refresh = await tokens.readRefresh();
    if (refresh != null) {
      try {
        await send(
            Endpoints.accountsLogout, <String, dynamic>{'refresh': refresh});
      } on ApiException {
        // The tokens are removed locally below.
      }
    }
    await clear();
  }

  /// Removes the session from this device.
  Future<void> clear() async {
    await tokens.clear();
    await users.clear();
  }

  Future<String> register(RegisterRequest request) =>
      send(Endpoints.accountsRegister, request.toJson());

  Future<String> updateProfile(UpdateProfileRequest request) =>
      send(Endpoints.accountsUpdateProfile, request.toJson());

  /// Changing the password signs out every device; the backend sends new
  /// tokens so that this one stays signed in.
  Future<String> changePassword(ChangePasswordRequest request) async {
    final response = await api.call(Endpoints.accountsChangePassword,
        data: request.toJson());
    final fresh = asJson(response.data['tokens']);
    final access = asString(fresh['access']);
    final refresh = asString(fresh['refresh']);
    if (access.isNotEmpty && refresh.isNotEmpty) {
      await tokens.save(access: access, refresh: refresh);
    }
    return response.message ?? 'Done';
  }

  Future<String> sendOtp(SendOtpRequest request) =>
      send(Endpoints.accountsSendOtp, request.toJson());

  /// Returns the backend message and, for a password reset, the token that
  /// [resetPassword] needs (empty otherwise).
  Future<({String message, String resetToken})> verifyOtp(
      VerifyOtpRequest request) async {
    final response =
        await api.call(Endpoints.accountsVerifyOtp, data: request.toJson());
    return (
      message: response.message ?? 'Done',
      resetToken: asString(response.data['reset_token']),
    );
  }

  Future<String> resetPassword(ResetPasswordRequest request) =>
      send(Endpoints.accountsResetPassword, request.toJson());
}
