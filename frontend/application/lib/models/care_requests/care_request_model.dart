// Response models. Field names follow the backend serializers.
import '../../utils/json.dart';
import '../base_model.dart';

class CareRequestModel extends BaseModel {
  const CareRequestModel({
    required int id,
    required this.customer,
    required this.customerEmail,
    required this.patient,
    required this.patientName,
    required this.service,
    required this.serviceName,
    required this.address,
    required this.addressDetails,
    this.medicalCondition,
    this.injuryDetails,
    this.additionalRequirements,
    required this.preferredDate,
    this.preferredTime,
    this.durationDays = 1,
    this.estimatedAmount,
    this.handledByName,
    this.acceptedByMe = false,
    this.acceptedByOther = false,
    this.customerName,
    this.customerPhone,
    this.caretakers = const [],
    required this.status,
    required this.adminNotes,
    required this.rejectionReason,
    required this.createdAt,
    required this.updatedAt,
  }) : super(id);

  final int customer;
  final String customerEmail;
  final int patient;
  final String patientName;
  final int service;
  final String serviceName;
  final int address;
  final String addressDetails;
  final String? medicalCondition;
  final String? injuryDetails;
  final String? additionalRequirements;
  final String preferredDate;
  final String? preferredTime;
  final int durationDays;
  final String? estimatedAmount;
  final String? handledByName;
  final bool acceptedByMe;
  final bool acceptedByOther;
  final String? customerName;
  final String? customerPhone;
  final List<Json> caretakers;
  final String status;
  final String adminNotes;
  final String rejectionReason;
  final String createdAt;
  final String updatedAt;

  factory CareRequestModel.fromJson(Json j) => CareRequestModel(
        id: asInt(j['id']),
        customer: asInt(j['customer']),
        customerEmail: asString(j['customer_email']),
        patient: asInt(j['patient']),
        patientName: asString(j['patient_name']),
        service: asInt(j['service']),
        serviceName: asString(j['service_name']),
        address: asInt(j['address']),
        addressDetails: asString(j['address_details']),
        medicalCondition: asStringOrNull(j['medical_condition']),
        injuryDetails: asStringOrNull(j['injury_details']),
        additionalRequirements: asStringOrNull(j['additional_requirements']),
        preferredDate: asString(j['preferred_date']),
        preferredTime: asStringOrNull(j['preferred_time']),
        durationDays: asInt(j['duration_days'], 1),
        estimatedAmount: asStringOrNull(j['estimated_amount']),
        handledByName: asStringOrNull(j['handled_by_name']),
        acceptedByMe: j['accepted_by_me'] == true,
        acceptedByOther: j['accepted_by_other'] == true,
        customerName: asStringOrNull(j['customer_name']),
        customerPhone: asStringOrNull(j['customer_phone']),
        caretakers: asJsonList(j['caretakers']),
        status: asString(j['status']),
        adminNotes: asString(j['admin_notes']),
        rejectionReason: asString(j['rejection_reason']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
      );
}
