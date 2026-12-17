// Response models. Field names follow the backend serializers.
import '../../utils/json.dart';
import '../base_model.dart';

class ServiceTrackingModel extends BaseModel {
  const ServiceTrackingModel({
    required int id,
    required this.assignment,
    required this.assignmentId,
    required this.caretaker,
    required this.caretakerEmail,
    this.serviceDate,
    required this.status,
    this.startedAt,
    this.endedAt,
    required this.durationMinutes,
    this.startLocation,
    this.endLocation,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  }) : super(id);

  final int assignment;
  final int assignmentId;
  final int caretaker;
  final String caretakerEmail;
  final String? serviceDate;
  final String status;
  final String? startedAt;
  final String? endedAt;
  final int durationMinutes;
  final String? startLocation;
  final String? endLocation;
  final String? notes;
  final String createdAt;
  final String updatedAt;

  factory ServiceTrackingModel.fromJson(Json j) => ServiceTrackingModel(
        id: asInt(j['id']),
        assignment: asInt(j['assignment']),
        assignmentId: asInt(j['assignment_id']),
        caretaker: asInt(j['caretaker']),
        caretakerEmail: asString(j['caretaker_email']),
        serviceDate: asStringOrNull(j['service_date']),
        status: asString(j['status']),
        startedAt: asStringOrNull(j['started_at']),
        endedAt: asStringOrNull(j['ended_at']),
        durationMinutes: asInt(j['duration_minutes']),
        startLocation: asStringOrNull(j['start_location']),
        endLocation: asStringOrNull(j['end_location']),
        notes: asStringOrNull(j['notes']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
      );
}
