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
    this.customerName,
    this.workStatus,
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
  final String? customerName;
  final String? workStatus;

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
        customerName: asStringOrNull(j['customer_name']),
        workStatus: asStringOrNull(j['work_status']),
      );
}
