import '../api/api_endpoints.dart';
import '../models/reports/report_model.dart';
import '../models/response/dashboard_responses.dart';
import '../models/request/report_requests.dart';
import 'base_service.dart';

class ReportService extends BaseService {
  const ReportService(super.api);

  Future<String> generate(ReportGenerateRequest request) =>
      send(Endpoints.reportsGenerate, request.toJson());

  Future<List<ReportModel>> all() =>
      fetchList(Endpoints.reportsAllList, ReportModel.fromJson);

  Future<List<ReportModel>> mine() =>
      fetchList(Endpoints.reportsMyList, ReportModel.fromJson);

  Future<String> update(ReportUpdateRequest request) =>
      send(Endpoints.reportsUpdate, request.toJson());

  Future<String> delete(int id) =>
      send(Endpoints.reportsDelete, <String, dynamic>{'report_id': id});

  Future<String> regenerate(int id) =>
      send(Endpoints.reportsRegenerate, <String, dynamic>{'report_id': id});

  Future<List<ReportModel>> byType(String type) =>
      fetchList(Endpoints.reportsFilterType, ReportModel.fromJson, data: <String, dynamic>{'report_type': type});

  Future<List<ReportModel>> byDate(String? from, String? to) => fetchList(
      Endpoints.reportsFilterDate, ReportModel.fromJson,
      data: <String, dynamic>{
        if (from != null) 'date_from': from,
        if (to != null) 'date_to': to,
      });

  Future<ReportDashboard> dashboard() =>
      fetchOne(Endpoints.reportsDashboard, ReportDashboard.fromJson);
}
