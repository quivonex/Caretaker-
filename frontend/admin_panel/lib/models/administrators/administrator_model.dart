// Response models. Field names follow the backend serializers.
import '../../utils/json.dart';
import '../base_model.dart';

class AdministratorModel extends BaseModel {
  const AdministratorModel({
    required int id,
    required this.user,
    required this.email,
    required this.phone,
    required this.firstName,
    required this.lastName,
    required this.role,
    required this.employeeCode,
    this.designation,
    this.joiningDate,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  }) : super(id);

  final int user;
  final String email;
  final String phone;
  final String firstName;
  final String lastName;
  final String role;
  final String employeeCode;
  final String? designation;
  final String? joiningDate;
  final bool isActive;
  final String createdAt;
  final String updatedAt;

  factory AdministratorModel.fromJson(Json j) => AdministratorModel(
        id: asInt(j['id']),
        user: asInt(j['user']),
        email: asString(j['email']),
        phone: asString(j['phone']),
        firstName: asString(j['first_name']),
        lastName: asString(j['last_name']),
        role: asString(j['role']),
        employeeCode: asString(j['employee_code']),
        designation: asStringOrNull(j['designation']),
        joiningDate: asStringOrNull(j['joining_date']),
        isActive: asBool(j['is_active']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
      );

  Json toJson() => <String, dynamic>{
        'id': id,
        'user': user,
        'email': email,
        'phone': phone,
        'first_name': firstName,
        'last_name': lastName,
        'role': role,
        'employee_code': employeeCode,
        'designation': designation,
        'joining_date': joiningDate,
        'is_active': isActive,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };
}

class RegionModel extends BaseModel {
  const RegionModel({
    required int id,
    required this.administrator,
    required this.state,
    this.district,
    this.taluka,
    this.village,
    this.assignedBy,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.stateName,
    this.districtName,
    this.talukaName,
    this.villageName,
  }) : super(id);

  final String? stateName;
  final String? districtName;
  final String? talukaName;

  /// "Pimpri (411018)".
  final String? villageName;

  final int administrator;
  final int state;
  final int? district;
  final int? taluka;
  final int? village;
  final int? assignedBy;
  final bool isActive;
  final String createdAt;
  final String updatedAt;

  factory RegionModel.fromJson(Json j) => RegionModel(
        id: asInt(j['id']),
        administrator: asInt(j['administrator']),
        state: asInt(j['state']),
        district: asIntOrNull(j['district']),
        taluka: asIntOrNull(j['taluka']),
        village: asIntOrNull(j['village']),
        assignedBy: asIntOrNull(j['assigned_by']),
        isActive: asBool(j['is_active']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
        stateName: asStringOrNull(j['state_name']),
        districtName: asStringOrNull(j['district_name']),
        talukaName: asStringOrNull(j['taluka_name']),
        villageName: asStringOrNull(j['village_name']),
      );
}
