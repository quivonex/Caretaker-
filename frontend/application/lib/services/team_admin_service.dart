import '../api/api_endpoints.dart';
import '../api/upload_file.dart';
import '../models/assignments/assignment_model.dart';
import '../models/attendance/attendance_model.dart';
import '../models/team/team_models.dart';
import '../utils/json.dart';
import 'base_service.dart';

/// Attendance list with its totals.
class TeamAttendance {
  const TeamAttendance(this.items, this.present, this.absent, this.totalHours);
  final List<AttendanceModel> items;
  final int present;
  final int absent;
  final double totalHours;
}

/// Calls used by the caretaker admin (and the caretaker's work status).
class TeamAdminService extends BaseService {
  const TeamAdminService(super.api);

  Future<List<TeamMember>> team() =>
      fetchList(Endpoints.team, TeamMember.fromJson);

  /// Mails an OTP to the new caretaker's e-mail address.
  Future<String> sendRegistrationOtp(String email) =>
      send(Endpoints.registrationOtp, <String, dynamic>{'email': email});

  /// Checks the OTP; returns the employee code the caretaker will get.
  Future<String> verifyRegistrationOtp(String email, String otp) async {
    final r = await api.call(Endpoints.registrationVerify,
        data: <String, dynamic>{'email': email, 'otp': otp});
    return asString(asJson(r.raw['data'])['employee_code']);
  }

  /// Creates the caretaker account (needs the e-mail OTP). [values]:
  /// email, otp, password, first_name, last_name, phone, employee_code ...
  Future<String> registerCaretaker(Json values) => send(
      Endpoints.caretakersCreateAccount,
      <String, dynamic>{
        for (final e in values.entries)
          if (e.value != null && '${e.value}'.trim().isNotEmpty) e.key: '${e.value}'.trim(),
      });

  Future<String> acceptRequest(int requestId, {String? notes}) =>
      send(Endpoints.requestAccept, <String, dynamic>{
        'request_id': requestId,
        if (notes != null && notes.isNotEmpty) 'admin_notes': notes,
      });

  Future<String> rejectRequest(int requestId, String reason) =>
      send(Endpoints.requestReject,
          <String, dynamic>{'request_id': requestId, 'rejection_reason': reason});

  Future<List<AssignmentModel>> teamWork({String? workStatus, int? caretakerId}) =>
      fetchList(Endpoints.teamWork, AssignmentModel.fromJson,
          data: <String, dynamic>{
            if (workStatus != null) 'work_status': workStatus,
            if (caretakerId != null) 'caretaker_id': caretakerId,
          });

  /// Caretaker: progress on an accepted job.
  Future<String> updateWorkStatus(int assignmentId, String workStatus,
          {String? notes}) =>
      send(Endpoints.workStatus, <String, dynamic>{
        'assignment_id': assignmentId,
        'work_status': workStatus,
        if (notes != null && notes.isNotEmpty) 'work_notes': notes,
      });

  Future<TeamAttendance> attendance({
    int? caretakerId,
    String? dateFrom,
    String? dateTo,
    String? status,
    bool withLocation = false,
  }) async {
    final raw = (await api.call(Endpoints.teamAttendance, data: <String, dynamic>{
      if (caretakerId != null) 'caretaker_id': caretakerId,
      if (dateFrom != null) 'date_from': dateFrom,
      if (dateTo != null) 'date_to': dateTo,
      if (status != null) 'status': status,
      if (withLocation) 'with_location': true,
    }))
        .raw;
    final s = asJson(raw['summary']);
    return TeamAttendance(
      asJsonList(raw['data']).map(AttendanceModel.fromJson).toList(),
      asInt(s['present']),
      asInt(s['absent']),
      double.tryParse('${s['total_hours']}') ?? 0,
    );
  }

  Future<PaymentsOverview> paymentsOverview() async =>
      PaymentsOverview.fromJson((await api.call(Endpoints.paymentsOverview)).raw);

  Future<AdminProfile> myProfile() =>
      fetchOne(Endpoints.adminMyProfile, AdminProfile.fromJson);

  Future<String> updateMyProfile(Json values, [UploadFile? photo]) async {
    final data = <String, dynamic>{
      for (final e in values.entries)
        if (e.key != 'profile_photo' && e.value != null && '${e.value}'.trim().isNotEmpty)
          e.key: e.value,
    };
    return (await api.call(Endpoints.adminMyProfileUpdate,
                data: data, file: photo, fileField: 'profile_photo'))
            .message ??
        'Profile updated.';
  }
}
