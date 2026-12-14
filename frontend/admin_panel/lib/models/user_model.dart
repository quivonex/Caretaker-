import '../utils/json.dart';
import 'base_model.dart';

/// The signed in account (`/accounts/login/` and `/accounts/profile/`).
class UserModel extends BaseModel {
  const UserModel({
    required int id,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.role,
    required this.isVerified,
    this.phone,
    this.isActive,
    this.createdAt,
  }) : super(id);

  final String email;
  final String firstName;
  final String lastName;
  final String role;
  final bool isVerified;
  final String? phone;
  final bool? isActive;
  final String? createdAt;

  String get displayName {
    final name = '$firstName $lastName'.trim();
    return name.isEmpty ? email : name;
  }

  factory UserModel.fromJson(Json j) => UserModel(
        id: asInt(j['id']),
        email: asString(j['email']),
        firstName: asString(j['first_name']),
        lastName: asString(j['last_name']),
        role: asString(j['role']),
        isVerified: asBool(j['is_verified']),
        phone: asStringOrNull(j['phone']),
        isActive: j['is_active'] == null ? null : asBool(j['is_active']),
        createdAt: asStringOrNull(j['created_at']),
      );

  Json toJson() => <String, dynamic>{
        'id': id,
        'email': email,
        'first_name': firstName,
        'last_name': lastName,
        'role': role,
        'is_verified': isVerified,
        'phone': phone,
        'is_active': isActive,
        'created_at': createdAt,
      };
}
