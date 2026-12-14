// Response models. Field names follow the backend serializers.
import '../../utils/json.dart';
import '../base_model.dart';

class AttendanceModel extends BaseModel {
  const AttendanceModel({
    required int id,
    required this.caretaker,
    required this.caretakerEmail,
    this.assignment,
    this.assignmentId,
    required this.attendanceDate,
    this.checkIn,
    this.checkOut,
    this.status,
    required this.workingHours,
    this.checkInLocation,
    this.checkInPhoto,
    this.checkOutPhoto,
    this.checkInMapUrl,
    this.checkOutMapUrl,
    this.checkOutLocation,
    this.remarks,
    required this.createdAt,
    required this.updatedAt,
  }) : super(id);

  final int caretaker;
  final String caretakerEmail;
  final int? assignment;
  final int? assignmentId;
  final String attendanceDate;
  final String? checkIn;
  final String? checkOut;
  final String? status;
  final String workingHours;
  final String? checkInLocation;
  final String? checkInPhoto;
  final String? checkOutPhoto;
  final String? checkInMapUrl;
  final String? checkOutMapUrl;
  final String? checkOutLocation;
  final String? remarks;
  final String createdAt;
  final String updatedAt;

  factory AttendanceModel.fromJson(Json j) => AttendanceModel(
        id: asInt(j['id']),
        caretaker: asInt(j['caretaker']),
        caretakerEmail: asString(j['caretaker_email']),
        assignment: asIntOrNull(j['assignment']),
        assignmentId: asIntOrNull(j['assignment_id']),
        attendanceDate: asString(j['attendance_date']),
        checkIn: asStringOrNull(j['check_in']),
        checkOut: asStringOrNull(j['check_out']),
        status: asStringOrNull(j['status']),
        workingHours: asString(j['working_hours']),
        checkInLocation: asStringOrNull(j['check_in_location']),
        checkInPhoto: asStringOrNull(j['check_in_photo']),
        checkOutPhoto: asStringOrNull(j['check_out_photo']),
        checkInMapUrl: asStringOrNull(j['check_in_map_url']),
        checkOutMapUrl: asStringOrNull(j['check_out_map_url']),
        checkOutLocation: asStringOrNull(j['check_out_location']),
        remarks: asStringOrNull(j['remarks']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
      );
}
