// Request bodies. Keys match the backend serializers exactly.
import '../../utils/json.dart';
import 'api_request.dart';

class CheckInRequest extends ApiRequest {
  const CheckInRequest({
    this.assignment,
    this.checkInLocation,
    this.remarks,
  });

  final int? assignment;
  final String? checkInLocation;
  final String? remarks;

  /// Builds the request from form values keyed by backend field name.
  factory CheckInRequest.fromForm(Json v) => CheckInRequest(
        assignment: asIntOrNull(v['assignment']),
        checkInLocation: v['check_in_location']?.toString(),
        remarks: v['remarks']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'assignment': assignment,
        'check_in_location': checkInLocation,
        'remarks': remarks,
      });
}

class CheckOutRequest extends ApiRequest {
  const CheckOutRequest({
    required this.attendanceId,
    this.checkOutLocation,
  });

  final int attendanceId;
  final String? checkOutLocation;

  /// Builds the request from form values keyed by backend field name.
  factory CheckOutRequest.fromForm(Json v) => CheckOutRequest(
        attendanceId: asInt(v['attendance_id']),
        checkOutLocation: v['check_out_location']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'attendance_id': attendanceId,
        'check_out_location': checkOutLocation,
      });
}

class AttendanceUpdateRequest extends ApiRequest {
  const AttendanceUpdateRequest({
    required this.attendanceId,
    this.assignment,
    this.attendanceDate,
    this.checkIn,
    this.checkOut,
    this.status,
    this.remarks,
    this.checkInLocation,
    this.checkOutLocation,
  });

  final int attendanceId;
  final int? assignment;
  final String? attendanceDate;
  final String? checkIn;
  final String? checkOut;
  final String? status;
  final String? remarks;
  final String? checkInLocation;
  final String? checkOutLocation;

  /// Builds the request from form values keyed by backend field name.
  factory AttendanceUpdateRequest.fromForm(Json v) => AttendanceUpdateRequest(
        attendanceId: asInt(v['attendance_id']),
        assignment: asIntOrNull(v['assignment']),
        attendanceDate: v['attendance_date']?.toString(),
        checkIn: v['check_in']?.toString(),
        checkOut: v['check_out']?.toString(),
        status: v['status']?.toString(),
        remarks: v['remarks']?.toString(),
        checkInLocation: v['check_in_location']?.toString(),
        checkOutLocation: v['check_out_location']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'attendance_id': attendanceId,
        'assignment': assignment,
        'attendance_date': attendanceDate,
        'check_in': checkIn,
        'check_out': checkOut,
        'status': status,
        'remarks': remarks,
        'check_in_location': checkInLocation,
        'check_out_location': checkOutLocation,
      });
}
