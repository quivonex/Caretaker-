// Response models. Field names follow the backend serializers.
import '../../utils/json.dart';
import '../base_model.dart';

class PatientModel extends BaseModel {
  const PatientModel({
    required int id,
    required this.patientName,
    required this.dateOfBirth,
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
    required this.isPrimary,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.addressDetails,
    this.addressData = const <String, dynamic>{},
  }) : super(id);

  final String patientName;
  final String dateOfBirth;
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

  /// Age from the backend, or worked out from the date of birth.
  int? get ageYears => age ?? ageFromDob(dateOfBirth);
  final bool isPrimary;
  final bool isActive;
  final String createdAt;
  final String updatedAt;

  /// The patient's address as one line, e.g. "12 MG Road, Pune, 411001".
  final String? addressDetails;

  /// The address split into its fields (address_line_1, city, ...).
  final Json addressData;

  String? addressPart(String key) => asStringOrNull(addressData[key]);

  factory PatientModel.fromJson(Json j) => PatientModel(
    id: asInt(j['id']),
    patientName: asString(j['patient_name']),
    dateOfBirth: asString(j['date_of_birth']),
    gender: asString(j['gender']),
    relationship: asStringOrNull(j['relationship']),
    phone: asStringOrNull(j['phone']),
    bloodGroup: asStringOrNull(j['blood_group']),
    medicalCondition: asStringOrNull(j['medical_condition']),
    allergies: asStringOrNull(j['allergies']),
    specialInstructions: asStringOrNull(j['special_instructions']),
    age: asIntOrNull(j['age']),
    doctorName: asStringOrNull(j['doctor_name']),
    doctorPhone: asStringOrNull(j['doctor_phone']),
    doctorHospital: asStringOrNull(j['doctor_hospital']),
    isPrimary: asBool(j['is_primary']),
    isActive: asBool(j['is_active']),
    createdAt: asString(j['created_at']),
    updatedAt: asString(j['updated_at']),
    addressDetails: asStringOrNull(j['address_details']),
    addressData: asJson(j['address_data']),
  );
}
