import '../api/api_endpoints.dart';
import '../api/api_service.dart';
import '../models/request/auth_requests.dart';
import '../models/response/auth_responses.dart';
import '../models/user_model.dart';
import '../storage/token_storage.dart';
import '../storage/user_storage.dart';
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

  /// The backend has no logout endpoint: the tokens are removed locally.
  Future<void> clear() async {
    await tokens.clear();
    await users.clear();
  }

  Future<String> register(RegisterRequest request) =>
      send(Endpoints.accountsRegister, request.toJson());

  Future<String> updateProfile(UpdateProfileRequest request) =>
      send(Endpoints.accountsUpdateProfile, request.toJson());

  Future<String> changePassword(ChangePasswordRequest request) =>
      send(Endpoints.accountsChangePassword, request.toJson());

  Future<String> sendOtp(SendOtpRequest request) =>
      send(Endpoints.accountsSendOtp, request.toJson());

  Future<String> verifyOtp(VerifyOtpRequest request) =>
      send(Endpoints.accountsVerifyOtp, request.toJson());

  Future<String> resetPassword(ResetPasswordRequest request) =>
      send(Endpoints.accountsResetPassword, request.toJson());
}
