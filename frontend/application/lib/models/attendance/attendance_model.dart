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
    this.checkOutLocation,
    this.remarks,
    this.checkInPhoto,
    this.caretakerName,
    this.checkOutPhoto,
    this.checkInMapUrl,
    this.checkOutMapUrl,
    this.patientName,
    this.serviceName,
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
  final String? checkOutLocation;
  final String? remarks;
  final String? checkInPhoto;
  final String? caretakerName;
  final String? checkOutPhoto;
  final String? checkInMapUrl;
  final String? checkOutMapUrl;
  final String? patientName;
  final String? serviceName;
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
        checkOutLocation: asStringOrNull(j['check_out_location']),
        remarks: asStringOrNull(j['remarks']),
        checkInPhoto: asStringOrNull(j['check_in_photo']),
        caretakerName: asStringOrNull(j['caretaker_name']),
        checkOutPhoto: asStringOrNull(j['check_out_photo']),
        checkInMapUrl: asStringOrNull(j['check_in_map_url']),
        checkOutMapUrl: asStringOrNull(j['check_out_map_url']),
        patientName: asStringOrNull(j['patient_name']),
        serviceName: asStringOrNull(j['service_name']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
      );
}

/// One day of a weekly / monthly booking (/attendance/by-assignment/).
class DayAttendance {
  const DayAttendance({
    required this.date,
    required this.status,
    this.checkInTime,
    this.checkOutTime,
    this.remarks,
  });

  /// YYYY-MM-DD.
  final String date;

  /// PRESENT | ABSENT | HALF_DAY | LEAVE | NOT_MARKED.
  final String status;
  final String? checkInTime;
  final String? checkOutTime;
  final String? remarks;

  factory DayAttendance.fromJson(Json j) => DayAttendance(
        date: asString(j['date']).split('T').first,
        status: asString(j['status'], 'NOT_MARKED'),
        checkInTime: asStringOrNull(j['check_in_time']),
        checkOutTime: asStringOrNull(j['check_out_time']),
        remarks: asStringOrNull(j['remarks']),
      );
}
