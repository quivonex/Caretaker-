import '../api/api_endpoints.dart';
import '../models/audit_logs/audit_log_model.dart';
import '../models/response/dashboard_responses.dart';
import '../models/request/audit_log_requests.dart';
import 'base_service.dart';

class AuditLogService extends BaseService {
  const AuditLogService(super.api);

  Future<String> create(AuditLogCreateRequest request) =>
      send(Endpoints.auditLogsCreate, request.toJson());

  Future<List<AuditLogModel>> all() =>
      fetchList(Endpoints.auditLogsAllList, AuditLogModel.fromJson);

  Future<List<AuditLogModel>> byModule(String module) =>
      fetchList(Endpoints.auditLogsFilterModule, AuditLogModel.fromJson, data: <String, dynamic>{'module': module});

  Future<List<AuditLogModel>> byAction(String action) =>
      fetchList(Endpoints.auditLogsFilterAction, AuditLogModel.fromJson, data: <String, dynamic>{'action': action});

  Future<List<AuditLogModel>> byDate(String? from, String? to) => fetchList(
      Endpoints.auditLogsFilterDate, AuditLogModel.fromJson,
      data: <String, dynamic>{
        if (from != null) 'date_from': from,
        if (to != null) 'date_to': to,
      });

  Future<List<AuditLogModel>> byUser(int userId) =>
      fetchList(Endpoints.auditLogsFilterUser, AuditLogModel.fromJson, data: <String, dynamic>{'user_id': userId});

  Future<List<AuditLogModel>> search(String text) =>
      fetchList(Endpoints.auditLogsSearch, AuditLogModel.fromJson, data: <String, dynamic>{'search': text});

  Future<AuditDashboard> dashboard() =>
      fetchOne(Endpoints.auditLogsDashboard, AuditDashboard.fromJson);
}
