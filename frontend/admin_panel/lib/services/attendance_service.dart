import '../api/api_endpoints.dart';
import '../models/attendance/attendance_model.dart';
import '../models/request/attendance_requests.dart';
import 'base_service.dart';

class AttendanceService extends BaseService {
  const AttendanceService(super.api);

  Future<String> checkIn(CheckInRequest request) =>
      send(Endpoints.attendanceCheckIn, request.toJson());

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
}
