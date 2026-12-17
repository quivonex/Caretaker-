import '../../utils/json.dart';
import '../user_model.dart';

/// `data` of `/accounts/login/`.
class LoginResult {
  const LoginResult({
    required this.user,
    required this.access,
    required this.refresh,
  });

  final UserModel user;
  final String access;
  final String refresh;

  factory LoginResult.fromJson(Json j) {
    final tokens = asJson(j['tokens']);
    return LoginResult(
      user: UserModel.fromJson(asJson(j['user'])),
      access: asString(tokens['access']),
      refresh: asString(tokens['refresh']),
    );
  }
}
