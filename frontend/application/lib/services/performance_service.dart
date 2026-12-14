import '../api/api_endpoints.dart';
import '../models/performance/performance_model.dart';
import '../models/response/dashboard_responses.dart';
import '../models/request/performance_requests.dart';
import 'base_service.dart';

class PerformanceService extends BaseService {
  const PerformanceService(super.api);

  Future<String> generate(PerformanceGenerateRequest request) =>
      send(Endpoints.performanceGenerate, request.toJson());

  Future<List<PerformanceModel>> mine() =>
      fetchList(Endpoints.performanceMyList, PerformanceModel.fromJson);

  Future<List<PerformanceModel>> all() =>
      fetchList(Endpoints.performanceAllList, PerformanceModel.fromJson);

  Future<String> update(PerformanceUpdateRequest request) =>
      send(Endpoints.performanceUpdate, request.toJson());

  Future<String> delete(int id) =>
      send(Endpoints.performanceDelete, <String, dynamic>{'report_id': id});

  Future<List<PerformanceModel>> byStatus(String status) =>
      fetchList(Endpoints.performanceFilterStatus, PerformanceModel.fromJson, query: <String, dynamic>{'status': status});

  Future<List<PerformanceModel>> byDate(String start, String end) =>
      fetchList(Endpoints.performanceFilterDate, PerformanceModel.fromJson, query: <String, dynamic>{'start_date': start, 'end_date': end});

  Future<List<PerformanceModel>> byCaretaker(int userId) =>
      fetchList(Endpoints.performanceCaretakerList, PerformanceModel.fromJson, query: <String, dynamic>{'caretaker_id': userId});

  Future<PerformanceDashboard> dashboard() =>
      fetchOne(Endpoints.performanceDashboard, PerformanceDashboard.fromJson);
}
