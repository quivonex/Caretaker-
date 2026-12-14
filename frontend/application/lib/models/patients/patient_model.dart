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
    required this.isPrimary,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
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
  final bool isPrimary;
  final bool isActive;
  final String createdAt;
  final String updatedAt;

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
        isPrimary: asBool(j['is_primary']),
        isActive: asBool(j['is_active']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
      );
}
