import '../api/api_endpoints.dart';
import '../models/attendance/attendance_model.dart';
import '../models/request/attendance_requests.dart';
import '../api/upload_file.dart';
import '../utils/json.dart';
import 'base_service.dart';

class AttendanceService extends BaseService {
  const AttendanceService(super.api);

  Future<String> checkIn(CheckInRequest request) =>
      send(Endpoints.attendanceCheckIn, request.toJson());

  /// Check-in with GPS + a live camera photo. [data] holds
  /// assignment, check_in_latitude, check_in_longitude, check_in_accuracy,
  /// is_mocked, remarks.
  Future<String> checkInLive(Json data, UploadFile photo) async =>
      (await api.call(Endpoints.attendanceCheckIn,
                  data: data, file: photo, fileField: 'check_in_photo'))
              .message ??
          'Checked in.';

  /// Check-out with GPS (photo optional).
  Future<String> checkOutLive(Json data, [UploadFile? photo]) async =>
      (await api.call(Endpoints.attendanceCheckOut,
                  data: data, file: photo, fileField: 'check_out_photo'))
              .message ??
          'Checked out.';

  Future<String> checkOut(CheckOutRequest request) =>
      send(Endpoints.attendanceCheckOut, request.toJson());

  Future<List<AttendanceModel>> mine([String? date]) => fetchList(
      Endpoints.attendanceMyList, AttendanceModel.fromJson,
      data: <String, dynamic>{if (date != null) 'attendance_date': date});

  Future<List<AttendanceModel>> all() =>
      fetchList(Endpoints.attendanceAllList, AttendanceModel.fromJson);

  Future<String> update(AttendanceUpdateRequest request) =>
      send(Endpoints.attendanceUpdate, request.toJson());

  Future<String> delete(int id) =>
      send(Endpoints.attendanceDelete, <String, dynamic>{'attendance_id': id});

  Future<List<AttendanceModel>> byDate(String date) =>
      fetchList(Endpoints.attendanceFilterDate, AttendanceModel.fromJson, data: <String, dynamic>{'attendance_date': date});

  Future<List<AttendanceModel>> monthly(int year, int month) =>
      fetchList(Endpoints.attendanceMonthly, AttendanceModel.fromJson, data: <String, dynamic>{'year': year, 'month': month});

  Future<List<AttendanceModel>> byCaretaker(int userId) =>
      fetchList(Endpoints.attendanceFilterCaretaker, AttendanceModel.fromJson, data: <String, dynamic>{'caretaker_id': userId});

  /// One row per day of a weekly / monthly booking, newest last.
  Future<List<DayAttendance>> byAssignment(int assignmentId) =>
      fetchList(Endpoints.attendanceByAssignment, DayAttendance.fromJson,
          data: <String, dynamic>{'assignment_id': assignmentId});
}
