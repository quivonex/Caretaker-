// Request bodies. Keys match the backend serializers exactly.
import '../../utils/json.dart';
import 'api_request.dart';

class RegisterRequest extends ApiRequest {
  const RegisterRequest({
    this.firstName,
    this.lastName,
    required this.email,
    this.phone,
    required this.password,
    required this.confirmPassword,
  });

  final String? firstName;
  final String? lastName;
  final String email;
  final String? phone;
  final String password;
  final String confirmPassword;

  /// Builds the request from form values keyed by backend field name.
  factory RegisterRequest.fromForm(Json v) => RegisterRequest(
        firstName: v['first_name']?.toString(),
        lastName: v['last_name']?.toString(),
        email: asString(v['email']),
        phone: v['phone']?.toString(),
        password: asString(v['password']),
        confirmPassword: asString(v['confirm_password']),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'first_name': firstName,
        'last_name': lastName,
        'email': email,
        'phone': phone,
        'password': password,
        'confirm_password': confirmPassword,
      });
}

class LoginRequest extends ApiRequest {
  const LoginRequest({
    required this.email,
    required this.password,
  });

  final String email;
  final String password;

  /// Builds the request from form values keyed by backend field name.
  factory LoginRequest.fromForm(Json v) => LoginRequest(
        email: asString(v['email']),
        password: asString(v['password']),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'email': email,
        'password': password,
      });
}

class UpdateProfileRequest extends ApiRequest {
  const UpdateProfileRequest({
    this.firstName,
    this.lastName,
    this.phone,
  });

  final String? firstName;
  final String? lastName;
  final String? phone;

  /// Builds the request from form values keyed by backend field name.
  factory UpdateProfileRequest.fromForm(Json v) => UpdateProfileRequest(
        firstName: v['first_name']?.toString(),
        lastName: v['last_name']?.toString(),
        phone: v['phone']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'first_name': firstName,
        'last_name': lastName,
        'phone': phone,
      });
}

class SendOtpRequest extends ApiRequest {
  const SendOtpRequest({
    required this.email,
    required this.purpose,
  });

  final String email;
  final String purpose;

  /// Builds the request from form values keyed by backend field name.
  factory SendOtpRequest.fromForm(Json v) => SendOtpRequest(
        email: asString(v['email']),
        purpose: asString(v['purpose']),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'email': email,
        'purpose': purpose,
      });
}

class VerifyOtpRequest extends ApiRequest {
  const VerifyOtpRequest({
    required this.email,
    required this.otp,
    required this.purpose,
  });

  final String email;
  final String otp;
  final String purpose;

  /// Builds the request from form values keyed by backend field name.
  factory VerifyOtpRequest.fromForm(Json v) => VerifyOtpRequest(
        email: asString(v['email']),
        otp: asString(v['otp']),
        purpose: asString(v['purpose']),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'email': email,
        'otp': otp,
        'purpose': purpose,
      });
}

class ResetPasswordRequest extends ApiRequest {
  const ResetPasswordRequest({
    required this.email,
    required this.newPassword,
    required this.confirmPassword,
    required this.resetToken,
  });

  final String email;
  final String newPassword;
  final String confirmPassword;

  /// Proof from the backend that this device entered the OTP.
  final String resetToken;

  /// Builds the request from form values keyed by backend field name.
  factory ResetPasswordRequest.fromForm(Json v) => ResetPasswordRequest(
        email: asString(v['email']),
        newPassword: asString(v['new_password']),
        confirmPassword: asString(v['confirm_password']),
        resetToken: asString(v['reset_token']),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'email': email,
        'new_password': newPassword,
        'confirm_password': confirmPassword,
        'reset_token': resetToken,
      });
}

class ChangePasswordRequest extends ApiRequest {
  const ChangePasswordRequest({
    required this.oldPassword,
    required this.newPassword,
    required this.confirmPassword,
  });

  final String oldPassword;
  final String newPassword;
  final String confirmPassword;

  /// Builds the request from form values keyed by backend field name.
  factory ChangePasswordRequest.fromForm(Json v) => ChangePasswordRequest(
        oldPassword: asString(v['old_password']),
        newPassword: asString(v['new_password']),
        confirmPassword: asString(v['confirm_password']),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'old_password': oldPassword,
        'new_password': newPassword,
        'confirm_password': confirmPassword,
      });
}
