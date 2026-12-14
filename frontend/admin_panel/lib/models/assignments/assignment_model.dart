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
      );
}
