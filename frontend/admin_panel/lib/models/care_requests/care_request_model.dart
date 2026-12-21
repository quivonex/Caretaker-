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
    required this.status,
    this.careBasis,
    this.careLocation,
    this.careCenterName,
    this.timeFrom,
    this.timeTo,
    this.mealsBy,
    this.accommodationBy,
    this.patientAge,
    this.patientGender,
    this.doctorName,
    this.paymentStatus,
    required this.adminNotes,
    required this.rejectionReason,
    required this.createdAt,
    required this.updatedAt,
    this.durationDays,
    this.estimatedAmount,
    this.handledByEmail,
    this.handledByName,
    this.handledAt,
    this.customerName,
    this.customerPhone,
    this.caretakers = const [],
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
  final String status;
  final String? careBasis;
  final String? careLocation;
  final String? careCenterName;
  final String? timeFrom;
  final String? timeTo;
  final String? mealsBy;
  final String? accommodationBy;
  final int? patientAge;
  final String? patientGender;
  final String? doctorName;
  final String? paymentStatus;
  final String adminNotes;
  final String rejectionReason;
  final String createdAt;
  final String updatedAt;
  final int? durationDays;

  /// Price of the request worked out by the backend.
  final String? estimatedAmount;

  /// The caretaker admin who accepted the request.
  final String? handledByEmail;
  final String? handledByName;
  final String? handledAt;
  final String? customerName;
  final String? customerPhone;

  /// Caretakers the request was sent to, with their answer.
  final List<RequestCaretaker> caretakers;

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
        status: asString(j['status']),
        careBasis: asStringOrNull(j['care_basis']),
        careLocation: asStringOrNull(j['care_location']),
        careCenterName: asStringOrNull(j['care_center_name']),
        timeFrom: asStringOrNull(j['time_from']),
        timeTo: asStringOrNull(j['time_to']),
        mealsBy: asStringOrNull(j['meals_by']),
        accommodationBy: asStringOrNull(j['accommodation_by']),
        patientAge: asIntOrNull(j['patient_age']),
        patientGender: asStringOrNull(j['patient_gender']),
        doctorName: asStringOrNull(j['doctor_name']),
        paymentStatus: asStringOrNull(j['payment_status']),
        adminNotes: asString(j['admin_notes']),
        rejectionReason: asString(j['rejection_reason']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
        durationDays: asIntOrNull(j['duration_days']),
        estimatedAmount: asStringOrNull(j['estimated_amount']),
        handledByEmail: asStringOrNull(j['handled_by_email']),
        handledByName: asStringOrNull(j['handled_by_name']),
        handledAt: asStringOrNull(j['handled_at']),
        customerName: asStringOrNull(j['customer_name']),
        customerPhone: asStringOrNull(j['customer_phone']),
        caretakers: [
          for (final c in asJsonList(j['caretakers'])) RequestCaretaker.fromJson(c),
        ],
      );
}

/// One caretaker a care request was sent to.
class RequestCaretaker {
  const RequestCaretaker({
    required this.assignmentId,
    required this.caretakerId,
    required this.name,
    required this.status,
    this.workStatus,
  });

  final int assignmentId;
  final int caretakerId;
  final String name;

  /// Answer of the caretaker: ASSIGNED, ACCEPTED, REJECTED, COMPLETED...
  final String status;
  final String? workStatus;

  factory RequestCaretaker.fromJson(Json j) => RequestCaretaker(
        assignmentId: asInt(j['assignment_id']),
        caretakerId: asInt(j['caretaker_id']),
        name: asString(j['caretaker_name']),
        status: asString(j['status']),
        workStatus: asStringOrNull(j['work_status']),
      );
}
