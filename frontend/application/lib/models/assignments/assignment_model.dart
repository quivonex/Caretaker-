// Response models. Field names follow the backend serializers.
import '../../utils/json.dart';
import '../base_model.dart';

class AssignmentModel extends BaseModel {
  const AssignmentModel({
    required int id,
    required this.careRequest,
    required this.careRequestId,
    required this.caretaker,
    required this.caretakerEmail,
    this.assignedBy,
    required this.status,
    this.adminNotes,
    this.caretakerRemarks,
    required this.assignedAt,
    this.respondedAt,
    required this.updatedAt,
    required this.isActive,
    this.caretakerName,
    this.patientName,
    this.serviceName,
    this.medicalCondition,
    this.preferredDate,
    this.preferredTime,
    this.durationDays,
    this.customerName,
    this.customerPhone,
    this.careBasis,
    this.careLocation,
    this.careCenterName,
    this.accommodationBy,
    this.mealsBy,
    this.timeFrom,
    this.timeTo,
    this.patientAge,
    this.patientGender,
    this.contactVisibleFlag,
    this.visitAddress,
    this.statusLabel,
    this.workStatus,
    this.workStatusLabel,
    this.workNotes,
    this.workUpdatedAt,
    this.canRespondFlag,
  }) : super(id);

  final int careRequest;
  final int careRequestId;
  final int caretaker;
  final String caretakerEmail;
  final int? assignedBy;
  final String status;
  final String? adminNotes;
  final String? caretakerRemarks;
  final String assignedAt;
  final String? respondedAt;
  final String updatedAt;
  final bool isActive;
  final String? caretakerName;
  final String? patientName;
  final String? serviceName;
  final String? medicalCondition;
  final String? preferredDate;
  final String? preferredTime;
  final int? durationDays;
  final String? customerName;
  final String? customerPhone;

  /// DAILY | WEEKLY | MONTHLY: weekly and monthly mark attendance daily.
  final String? careBasis;
  final String? careLocation;
  final String? careCenterName;
  final String? accommodationBy;
  final String? mealsBy;
  final String? timeFrom;
  final String? timeTo;
  final int? patientAge;
  final String? patientGender;
  final bool? contactVisibleFlag;

  /// Customer contact is shown only after this caretaker accepted.
  bool get contactVisible =>
      contactVisibleFlag ?? (status == 'ACCEPTED' || status == 'COMPLETED');

  bool get isLongTerm => careBasis == 'WEEKLY' || careBasis == 'MONTHLY';
  final String? visitAddress;
  final String? statusLabel;
  final String? workStatus;
  final String? workStatusLabel;
  final String? workNotes;
  final String? workUpdatedAt;
  final bool? canRespondFlag;

  /// Accept / Reject buttons are shown only while this is true.
  bool get canRespond => canRespondFlag ?? status == 'ASSIGNED';

  /// Another caretaker accepted the same request first.
  bool get takenByOther => status == 'TAKEN';

  factory AssignmentModel.fromJson(Json j) => AssignmentModel(
        id: asInt(j['id']),
        careRequest: asInt(j['care_request']),
        careRequestId: asInt(j['care_request_id']),
        caretaker: asInt(j['caretaker']),
        caretakerEmail: asString(j['caretaker_email']),
        assignedBy: asIntOrNull(j['assigned_by']),
        status: asString(j['status']),
        adminNotes: asStringOrNull(j['admin_notes']),
        caretakerRemarks: asStringOrNull(j['caretaker_remarks']),
        assignedAt: asString(j['assigned_at']),
        respondedAt: asStringOrNull(j['responded_at']),
        updatedAt: asString(j['updated_at']),
        isActive: asBool(j['is_active']),
        caretakerName: asStringOrNull(j['caretaker_name']),
        patientName: asStringOrNull(j['patient_name']),
        serviceName: asStringOrNull(j['service_name']),
        medicalCondition: asStringOrNull(j['medical_condition']),
        preferredDate: asStringOrNull(j['preferred_date']),
        preferredTime: asStringOrNull(j['preferred_time']),
        durationDays: asIntOrNull(j['duration_days']),
        customerName: asStringOrNull(j['customer_name']),
        customerPhone: asStringOrNull(j['customer_phone']),
        careBasis: asStringOrNull(j['care_basis']),
        careLocation: asStringOrNull(j['care_location']),
        careCenterName: asStringOrNull(j['care_center_name']),
        accommodationBy: asStringOrNull(j['accommodation_by']),
        mealsBy: asStringOrNull(j['meals_by']),
        timeFrom: asStringOrNull(j['time_from']),
        timeTo: asStringOrNull(j['time_to']),
        patientAge: asIntOrNull(j['patient_age']),
        patientGender: asStringOrNull(j['patient_gender']),
        contactVisibleFlag:
            j['contact_visible'] is bool ? j['contact_visible'] as bool : null,
        visitAddress: asStringOrNull(j['visit_address']),
        statusLabel: asStringOrNull(j['status_label']),
        workStatus: asStringOrNull(j['work_status']),
        workStatusLabel: asStringOrNull(j['work_status_label']),
        workNotes: asStringOrNull(j['work_notes']),
        workUpdatedAt: asStringOrNull(j['work_updated_at']),
        canRespondFlag: j['can_respond'] == null ? null : asBool(j['can_respond']),
      );
}
