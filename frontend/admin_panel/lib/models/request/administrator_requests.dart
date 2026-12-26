// Request bodies. Keys match the backend serializers exactly.
import '../../utils/json.dart';
import 'api_request.dart';

class AdministratorCreateRequest extends ApiRequest {
  const AdministratorCreateRequest({
    required this.email,
    required this.password,
    required this.firstName,
    required this.employeeCode,
    this.lastName,
    this.phone,
    this.designation,
    this.joiningDate,
  });

  final String email;
  final String password;
  final String firstName;
  final String employeeCode;
  final String? lastName;
  final String? phone;
  final String? designation;
  final String? joiningDate;

  /// Builds the request from form values keyed by backend field name.
  factory AdministratorCreateRequest.fromForm(Json v) => AdministratorCreateRequest(
        email: asString(v['email']),
        password: asString(v['password']),
        firstName: asString(v['first_name']),
        employeeCode: asString(v['employee_code']),
        lastName: v['last_name']?.toString(),
        phone: v['phone']?.toString(),
        designation: v['designation']?.toString(),
        joiningDate: v['joining_date']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'email': email,
        'password': password,
        'first_name': firstName,
        'employee_code': employeeCode,
        'last_name': lastName,
        'phone': phone,
        'designation': designation,
        'joining_date': joiningDate,
      });
}

class AdministratorUpdateRequest extends ApiRequest {
  const AdministratorUpdateRequest({
    required this.adminId,
    this.lastUpdatedAt,
    this.firstName,
    this.lastName,
    this.phone,
    this.employeeCode,
    this.designation,
    this.joiningDate,
  });

  final int adminId;
  final String? lastUpdatedAt;
  final String? firstName;
  final String? lastName;
  final String? phone;
  final String? employeeCode;
  final String? designation;
  final String? joiningDate;

  /// Builds the request from form values keyed by backend field name.
  factory AdministratorUpdateRequest.fromForm(Json v) => AdministratorUpdateRequest(
        adminId: asInt(v['admin_id']),
        lastUpdatedAt: v['last_updated_at']?.toString(),
        firstName: v['first_name']?.toString(),
        lastName: v['last_name']?.toString(),
        phone: v['phone']?.toString(),
        employeeCode: v['employee_code']?.toString(),
        designation: v['designation']?.toString(),
        joiningDate: v['joining_date']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'admin_id': adminId,
        'last_updated_at': lastUpdatedAt,
        'first_name': firstName,
        'last_name': lastName,
        'phone': phone,
        'employee_code': employeeCode,
        'designation': designation,
        'joining_date': joiningDate,
      });
}

class RegionAssignRequest extends ApiRequest {
  const RegionAssignRequest({
    required this.adminId,
    required this.state,
    this.district,
    this.taluka,
    this.village,
    this.isActive,
  });

  final int adminId;
  final int state;
  final int? district;
  final int? taluka;
  final int? village;
  final bool? isActive;

  /// Builds the request from form values keyed by backend field name.
  factory RegionAssignRequest.fromForm(Json v) => RegionAssignRequest(
        adminId: asInt(v['admin_id']),
        state: asInt(v['state']),
        district: asIntOrNull(v['district']),
        taluka: asIntOrNull(v['taluka']),
        village: asIntOrNull(v['village']),
        isActive: v['is_active'] as bool?,
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'admin_id': adminId,
        'state': state,
        'district': district,
        'taluka': taluka,
        'village': village,
        'is_active': isActive,
      });
}

class RegionUpdateRequest extends ApiRequest {
  const RegionUpdateRequest({
    required this.assignmentId,
    this.state,
    this.district,
    this.taluka,
    this.village,
    this.isActive,
  });

  final int assignmentId;
  final int? state;
  final int? district;
  final int? taluka;
  final int? village;
  final bool? isActive;

  /// Builds the request from form values keyed by backend field name.
  factory RegionUpdateRequest.fromForm(Json v) => RegionUpdateRequest(
        assignmentId: asInt(v['assignment_id']),
        state: asIntOrNull(v['state']),
        district: asIntOrNull(v['district']),
        taluka: asIntOrNull(v['taluka']),
        village: asIntOrNull(v['village']),
        isActive: v['is_active'] as bool?,
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'assignment_id': assignmentId,
        'state': state,
        'district': district,
        'taluka': taluka,
        'village': village,
        'is_active': isActive,
      });
}
