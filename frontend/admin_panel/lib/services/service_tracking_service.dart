import '../api/api_endpoints.dart';
import '../models/service_tracking/service_tracking_model.dart';
import '../models/request/service_tracking_requests.dart';
import 'base_service.dart';

class ServiceTrackingService extends BaseService {
  const ServiceTrackingService(super.api);

  Future<String> start(TrackingStartRequest request) =>
      send(Endpoints.serviceTrackingStart, request.toJson());

  Future<List<ServiceTrackingModel>> mine() =>
      fetchList(Endpoints.serviceTrackingMyList, ServiceTrackingModel.fromJson);

  Future<List<ServiceTrackingModel>> all() =>
      fetchList(Endpoints.serviceTrackingAllList, ServiceTrackingModel.fromJson);

  Future<String> update(TrackingUpdateRequest request) =>
      send(Endpoints.serviceTrackingUpdate, request.toJson());

  Future<String> complete(TrackingCompleteRequest request) =>
      send(Endpoints.serviceTrackingComplete, request.toJson());

  Future<String> cancel(TrackingCancelRequest request) =>
      send(Endpoints.serviceTrackingCancel, request.toJson());

  Future<List<ServiceTrackingModel>> byStatus(String status) =>
      fetchList(Endpoints.serviceTrackingFilterStatus, ServiceTrackingModel.fromJson, data: <String, dynamic>{'status': status});

  Future<List<ServiceTrackingModel>> byDate(String date) =>
      fetchList(Endpoints.serviceTrackingFilterDate, ServiceTrackingModel.fromJson, data: <String, dynamic>{'service_date': date});

  Future<String> delete(int id) =>
      send(Endpoints.serviceTrackingDelete, <String, dynamic>{'tracking_id': id});
}
