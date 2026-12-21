// Request bodies. Keys match the backend serializers exactly.
import '../../utils/json.dart';
import 'api_request.dart';

/// Address keys the patient form sends with the patient.
const patientAddressKeys = <String>[
  'address_line_1',
  'address_line_2',
  'landmark',
  'city',
  'state',
  'pincode',
];

Json _addressFrom(Json v) => <String, dynamic>{
  for (final k in patientAddressKeys)
    if (v[k] != null) k: v[k].toString().trim(),
};

class PatientCreateRequest extends ApiRequest {
  const PatientCreateRequest({
    required this.patientName,
    this.dateOfBirth,
    required this.gender,
    this.relationship,
    this.phone,
    this.bloodGroup,
    this.medicalCondition,
    this.allergies,
    this.specialInstructions,
    this.age,
    this.doctorName,
    this.doctorPhone,
    this.doctorHospital,
    this.isPrimary,
    this.address = const <String, dynamic>{},
  });

  final String patientName;
  final String? dateOfBirth;
  final String gender;
  final String? relationship;
  final String? phone;
  final String? bloodGroup;
  final String? medicalCondition;
  final String? allergies;
  final String? specialInstructions;
  final int? age;
  final String? doctorName;
  final String? doctorPhone;
  final String? doctorHospital;
  final bool? isPrimary;
  final Json address;

  /// Builds the request from form values keyed by backend field name.
  factory PatientCreateRequest.fromForm(Json v) => PatientCreateRequest(
    patientName: asString(v['patient_name']),
    dateOfBirth: (v['date_of_birth'] ?? '').toString().isEmpty
        ? null
        : v['date_of_birth'].toString(),
    gender: asString(v['gender']),
    relationship: v['relationship']?.toString(),
    phone: v['phone']?.toString(),
    bloodGroup: v['blood_group']?.toString(),
    medicalCondition: v['medical_condition']?.toString(),
    allergies: v['allergies']?.toString(),
    specialInstructions: v['special_instructions']?.toString(),
    age: asIntOrNull(v['age']),
    doctorName: v['doctor_name']?.toString(),
    doctorPhone: v['doctor_phone']?.toString(),
    doctorHospital: v['doctor_hospital']?.toString(),
    isPrimary: v['is_primary'] as bool?,
    address: _addressFrom(v),
  );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
    'patient_name': patientName,
    'date_of_birth': dateOfBirth,
    'gender': gender,
    'relationship': relationship,
    'phone': phone,
    'blood_group': bloodGroup,
    'medical_condition': medicalCondition,
    'allergies': allergies,
    'special_instructions': specialInstructions,
    'age': age,
    'doctor_name': doctorName,
    'doctor_phone': doctorPhone,
    'doctor_hospital': doctorHospital,
    'is_primary': isPrimary,
    ...address,
  });
}

class PatientUpdateRequest extends ApiRequest {
  const PatientUpdateRequest({
    required this.patientId,
    this.patientName,
    this.dateOfBirth,
    this.gender,
    this.relationship,
    this.phone,
    this.bloodGroup,
    this.medicalCondition,
    this.allergies,
    this.specialInstructions,
    this.age,
    this.doctorName,
    this.doctorPhone,
    this.doctorHospital,
    this.isPrimary,
    this.address = const <String, dynamic>{},
  });

  final int patientId;
  final String? patientName;
  final String? dateOfBirth;
  final String? gender;
  final String? relationship;
  final String? phone;
  final String? bloodGroup;
  final String? medicalCondition;
  final String? allergies;
  final String? specialInstructions;
  final int? age;
  final String? doctorName;
  final String? doctorPhone;
  final String? doctorHospital;
  final bool? isPrimary;
  final Json address;

  /// Builds the request from form values keyed by backend field name.
  factory PatientUpdateRequest.fromForm(Json v) => PatientUpdateRequest(
    patientId: asInt(v['patient_id']),
    patientName: v['patient_name']?.toString(),
    dateOfBirth: v['date_of_birth']?.toString(),
    gender: v['gender']?.toString(),
    relationship: v['relationship']?.toString(),
    phone: v['phone']?.toString(),
    bloodGroup: v['blood_group']?.toString(),
    medicalCondition: v['medical_condition']?.toString(),
    allergies: v['allergies']?.toString(),
    specialInstructions: v['special_instructions']?.toString(),
    age: asIntOrNull(v['age']),
    doctorName: v['doctor_name']?.toString(),
    doctorPhone: v['doctor_phone']?.toString(),
    doctorHospital: v['doctor_hospital']?.toString(),
    isPrimary: v['is_primary'] as bool?,
    address: _addressFrom(v),
  );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
    'patient_id': patientId,
    'patient_name': patientName,
    'date_of_birth': dateOfBirth,
    'gender': gender,
    'relationship': relationship,
    'phone': phone,
    'blood_group': bloodGroup,
    'medical_condition': medicalCondition,
    'allergies': allergies,
    'special_instructions': specialInstructions,
    'age': age,
    'doctor_name': doctorName,
    'doctor_phone': doctorPhone,
    'doctor_hospital': doctorHospital,
    'is_primary': isPrimary,
    ...address,
  });
}
