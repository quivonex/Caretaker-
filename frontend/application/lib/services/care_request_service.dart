import '../api/api_endpoints.dart';
import '../models/care_requests/care_request_model.dart';
import '../models/request/care_request_requests.dart';
import 'base_service.dart';

class CareRequestService extends BaseService {
  const CareRequestService(super.api);

  Future<List<CareRequestModel>> mine() =>
      fetchList(Endpoints.careRequestsMyList, CareRequestModel.fromJson);

  Future<List<CareRequestModel>> all() =>
      fetchList(Endpoints.careRequestsAllList, CareRequestModel.fromJson);

  Future<CareRequestModel> detail(int id) =>
      fetchOne(Endpoints.careRequestsDetail, CareRequestModel.fromJson, data: <String, dynamic>{'request_id': id});

  Future<String> create(CareRequestCreateRequest request) =>
      send(Endpoints.careRequestsCreate, request.toJson());

  Future<String> update(CareRequestUpdateRequest request) =>
      send(Endpoints.careRequestsUpdate, request.toJson());

  Future<String> cancel(int id) =>
      send(Endpoints.careRequestsCancel, <String, dynamic>{'request_id': id});

  Future<String> updateStatus(CareRequestStatusRequest request) =>
      send(Endpoints.careRequestsUpdateStatus, request.toJson());

  Future<List<CareRequestModel>> byStatus(String status) =>
      fetchList(Endpoints.careRequestsFilterStatus, CareRequestModel.fromJson, data: <String, dynamic>{'status': status});

  Future<List<CareRequestModel>> byDate(String start, String end) =>
      fetchList(Endpoints.careRequestsFilterDate, CareRequestModel.fromJson, data: <String, dynamic>{'start_date': start, 'end_date': end});

  Future<List<CareRequestModel>> search(String text) =>
      fetchList(Endpoints.careRequestsSearch, CareRequestModel.fromJson, data: <String, dynamic>{'search': text});

  /// Customer accepts or rejects the caretaker the admin assigned.
  /// [decision] is ACCEPT or REJECT.
  Future<String> customerResponse(
          {required int requestId,
          required int caretakerId,
          required String decision,
          String? reason}) =>
      send(Endpoints.careRequestsCustomerResponse, <String, dynamic>{
        'request_id': requestId,
        'caretaker_id': caretakerId,
        'decision': decision,
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      });
}
