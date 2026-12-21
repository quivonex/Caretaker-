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
    this.careBasis,
    this.timeFrom,
    this.timeTo,
    this.careLocation,
    this.careCenter,
    this.careCenterName,
    this.accommodationBy,
    this.mealsBy,
    this.patientAge,
    this.patientGender,
    this.doctorName,
    this.contactVisible = false,
    this.paymentStatus,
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

  /// DAILY | WEEKLY | MONTHLY.
  final String? careBasis;
  final String? timeFrom;
  final String? timeTo;

  /// HOME | CENTER.
  final String? careLocation;
  final int? careCenter;
  final String? careCenterName;

  /// Who gives the caretaker a place to stay / food.
  final String? accommodationBy;
  final String? mealsBy;
  final int? patientAge;
  final String? patientGender;
  final String? doctorName;

  /// False until this caretaker accepted: the backend masks the phone.
  final bool contactVisible;

  /// Payment state of this request (PENDING, SUCCESS ... or null = unpaid).
  final String? paymentStatus;

  bool get isLongTerm => careBasis == 'WEEKLY' || careBasis == 'MONTHLY';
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
        careBasis: asStringOrNull(j['care_basis']),
        timeFrom: asStringOrNull(j['time_from']),
        timeTo: asStringOrNull(j['time_to']),
        careLocation: asStringOrNull(j['care_location']),
        careCenter: asIntOrNull(j['care_center']),
        careCenterName: asStringOrNull(j['care_center_name']),
        accommodationBy: asStringOrNull(j['accommodation_by']),
        mealsBy: asStringOrNull(j['meals_by']),
        patientAge: asIntOrNull(j['patient_age']),
        patientGender: asStringOrNull(j['patient_gender']),
        doctorName: asStringOrNull(j['doctor_name']),
        contactVisible: j['contact_visible'] == true || j['accepted_by_me'] == true,
        paymentStatus: asStringOrNull(j['payment_status']),
        status: asString(j['status']),
        adminNotes: asString(j['admin_notes']),
        rejectionReason: asString(j['rejection_reason']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
      );
}
