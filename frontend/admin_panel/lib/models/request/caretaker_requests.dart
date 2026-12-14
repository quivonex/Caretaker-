// Request bodies. Keys match the backend serializers exactly.
import '../../utils/json.dart';
import 'api_request.dart';

class CaretakerCreateRequest extends ApiRequest {
  const CaretakerCreateRequest({
    required this.user,
    required this.employeeCode,
    this.dateOfBirth,
    this.gender,
    this.address,
    this.state,
    this.district,
    this.taluka,
    this.village,
    this.pincode,
    this.qualification,
    this.experienceYears,
    this.skills,
    this.languages,
    this.emergencyContactName,
    this.emergencyContactNumber,
    this.joiningDate,
  });

  final int user;
  final String employeeCode;
  final String? dateOfBirth;
  final String? gender;
  final int? address;
  final int? state;
  final int? district;
  final int? taluka;
  final int? village;
  final String? pincode;
  final String? qualification;
  final int? experienceYears;
  final String? skills;
  final String? languages;
  final String? emergencyContactName;
  final String? emergencyContactNumber;
  final String? joiningDate;

  /// Builds the request from form values keyed by backend field name.
  factory CaretakerCreateRequest.fromForm(Json v) => CaretakerCreateRequest(
        user: asInt(v['user']),
        employeeCode: asString(v['employee_code']),
        dateOfBirth: v['date_of_birth']?.toString(),
        gender: v['gender']?.toString(),
        address: asIntOrNull(v['address']),
        state: asIntOrNull(v['state']),
        district: asIntOrNull(v['district']),
        taluka: asIntOrNull(v['taluka']),
        village: asIntOrNull(v['village']),
        pincode: v['pincode']?.toString(),
        qualification: v['qualification']?.toString(),
        experienceYears: asIntOrNull(v['experience_years']),
        skills: v['skills']?.toString(),
        languages: v['languages']?.toString(),
        emergencyContactName: v['emergency_contact_name']?.toString(),
        emergencyContactNumber: v['emergency_contact_number']?.toString(),
        joiningDate: v['joining_date']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'user': user,
        'employee_code': employeeCode,
        'date_of_birth': dateOfBirth,
        'gender': gender,
        'address': address,
        'state': state,
        'district': district,
        'taluka': taluka,
        'village': village,
        'pincode': pincode,
        'qualification': qualification,
        'experience_years': experienceYears,
        'skills': skills,
        'languages': languages,
        'emergency_contact_name': emergencyContactName,
        'emergency_contact_number': emergencyContactNumber,
        'joining_date': joiningDate,
      });
}

class CaretakerUpdateRequest extends ApiRequest {
  const CaretakerUpdateRequest({
    required this.caretakerId,
    this.employeeCode,
    this.dateOfBirth,
    this.gender,
    this.address,
    this.state,
    this.district,
    this.taluka,
    this.village,
    this.pincode,
    this.qualification,
    this.experienceYears,
    this.skills,
    this.languages,
    this.emergencyContactName,
    this.emergencyContactNumber,
    this.joiningDate,
  });

  final int caretakerId;
  final String? employeeCode;
  final String? dateOfBirth;
  final String? gender;
  final int? address;
  final int? state;
  final int? district;
  final int? taluka;
  final int? village;
  final String? pincode;
  final String? qualification;
  final int? experienceYears;
  final String? skills;
  final String? languages;
  final String? emergencyContactName;
  final String? emergencyContactNumber;
  final String? joiningDate;

  /// Builds the request from form values keyed by backend field name.
  factory CaretakerUpdateRequest.fromForm(Json v) => CaretakerUpdateRequest(
        caretakerId: asInt(v['caretaker_id']),
        employeeCode: v['employee_code']?.toString(),
        dateOfBirth: v['date_of_birth']?.toString(),
        gender: v['gender']?.toString(),
        address: asIntOrNull(v['address']),
        state: asIntOrNull(v['state']),
        district: asIntOrNull(v['district']),
        taluka: asIntOrNull(v['taluka']),
        village: asIntOrNull(v['village']),
        pincode: v['pincode']?.toString(),
        qualification: v['qualification']?.toString(),
        experienceYears: asIntOrNull(v['experience_years']),
        skills: v['skills']?.toString(),
        languages: v['languages']?.toString(),
        emergencyContactName: v['emergency_contact_name']?.toString(),
        emergencyContactNumber: v['emergency_contact_number']?.toString(),
        joiningDate: v['joining_date']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'caretaker_id': caretakerId,
        'employee_code': employeeCode,
        'date_of_birth': dateOfBirth,
        'gender': gender,
        'address': address,
        'state': state,
        'district': district,
        'taluka': taluka,
        'village': village,
        'pincode': pincode,
        'qualification': qualification,
        'experience_years': experienceYears,
        'skills': skills,
        'languages': languages,
        'emergency_contact_name': emergencyContactName,
        'emergency_contact_number': emergencyContactNumber,
        'joining_date': joiningDate,
      });
}

class MyProfileUpdateRequest extends ApiRequest {
  const MyProfileUpdateRequest({
    this.employeeCode,
    this.dateOfBirth,
    this.gender,
    this.address,
    this.state,
    this.district,
    this.taluka,
    this.village,
    this.pincode,
    this.qualification,
    this.experienceYears,
    this.skills,
    this.languages,
    this.emergencyContactName,
    this.emergencyContactNumber,
    this.joiningDate,
  });

  final String? employeeCode;
  final String? dateOfBirth;
  final String? gender;
  final int? address;
  final int? state;
  final int? district;
  final int? taluka;
  final int? village;
  final String? pincode;
  final String? qualification;
  final int? experienceYears;
  final String? skills;
  final String? languages;
  final String? emergencyContactName;
  final String? emergencyContactNumber;
  final String? joiningDate;

  /// Builds the request from form values keyed by backend field name.
  factory MyProfileUpdateRequest.fromForm(Json v) => MyProfileUpdateRequest(
        employeeCode: v['employee_code']?.toString(),
        dateOfBirth: v['date_of_birth']?.toString(),
        gender: v['gender']?.toString(),
        address: asIntOrNull(v['address']),
        state: asIntOrNull(v['state']),
        district: asIntOrNull(v['district']),
        taluka: asIntOrNull(v['taluka']),
        village: asIntOrNull(v['village']),
        pincode: v['pincode']?.toString(),
        qualification: v['qualification']?.toString(),
        experienceYears: asIntOrNull(v['experience_years']),
        skills: v['skills']?.toString(),
        languages: v['languages']?.toString(),
        emergencyContactName: v['emergency_contact_name']?.toString(),
        emergencyContactNumber: v['emergency_contact_number']?.toString(),
        joiningDate: v['joining_date']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'employee_code': employeeCode,
        'date_of_birth': dateOfBirth,
        'gender': gender,
        'address': address,
        'state': state,
        'district': district,
        'taluka': taluka,
        'village': village,
        'pincode': pincode,
        'qualification': qualification,
        'experience_years': experienceYears,
        'skills': skills,
        'languages': languages,
        'emergency_contact_name': emergencyContactName,
        'emergency_contact_number': emergencyContactNumber,
        'joining_date': joiningDate,
      });
}




/// Creates the caretaker's login and profile in one step.
class CaretakerAccountCreateRequest extends ApiRequest {
  const CaretakerAccountCreateRequest(this.values);

  final Json values;

  factory CaretakerAccountCreateRequest.fromForm(Json values) =>
      CaretakerAccountCreateRequest(values);

  @override
  Json toJson() => {
    for (final e in values.entries)
      if (e.value != null && '${e.value}'.trim().isNotEmpty) e.key: e.value,
  };
}
