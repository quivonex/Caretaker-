import '../api/api_endpoints.dart';
import '../models/complaints/complaint_model.dart';
import '../models/request/complaint_requests.dart';
import 'base_service.dart';

class ComplaintService extends BaseService {
  const ComplaintService(super.api);

  Future<String> create(ComplaintCreateRequest request) =>
      send(Endpoints.complaintsCreate, request.toJson());

  Future<List<ComplaintModel>> mine() =>
      fetchList(Endpoints.complaintsMyList, ComplaintModel.fromJson);

  Future<List<ComplaintModel>> all() =>
      fetchList(Endpoints.complaintsAllList, ComplaintModel.fromJson);

  Future<String> assign(ComplaintAssignRequest request) =>
      send(Endpoints.complaintsAssign, request.toJson());

  Future<String> updateStatus(ComplaintStatusRequest request) =>
      send(Endpoints.complaintsUpdateStatus, request.toJson());

  Future<String> update(ComplaintUpdateRequest request) =>
      send(Endpoints.complaintsUpdate, request.toJson());

  Future<String> delete(int id) =>
      send(Endpoints.complaintsDelete, <String, dynamic>{'complaint_id': id});

  Future<List<ComplaintModel>> byStatus(String status) =>
      fetchList(Endpoints.complaintsFilterStatus, ComplaintModel.fromJson, query: <String, dynamic>{'status': status});

  Future<List<ComplaintModel>> byPriority(String priority) =>
      fetchList(Endpoints.complaintsFilterPriority, ComplaintModel.fromJson, query: <String, dynamic>{'priority': priority});
}
