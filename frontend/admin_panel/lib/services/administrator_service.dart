import '../api/api_endpoints.dart';
import '../models/administrators/administrator_model.dart';
import '../models/request/administrator_requests.dart';
import '../utils/json.dart';
import 'base_service.dart';

class AdministratorService extends BaseService {
  const AdministratorService(super.api);

  Future<List<AdministratorModel>> administrators() =>
      fetchList(Endpoints.administratorsList, AdministratorModel.fromJson);

  Future<String> create(AdministratorCreateRequest request) =>
      send(Endpoints.administratorsCreate, request.toJson());

  Future<String> update(AdministratorUpdateRequest request) =>
      send(Endpoints.administratorsUpdate, request.toJson());

  Future<String> delete(int id) =>
      send(Endpoints.administratorsDelete, <String, dynamic>{'admin_id': id});

  Future<String> assignRegion(RegionAssignRequest request) =>
      send(Endpoints.administratorsAssignRegion, request.toJson());

  Future<String> updateRegion(RegionUpdateRequest request) =>
      send(Endpoints.administratorsUpdateRegion, request.toJson());

  /// [adminId] (profile id) is required for the super admin.
  Future<List<RegionModel>> regions([int? adminId]) => fetchList(
      Endpoints.administratorsMyRegion, RegionModel.fromJson,
      data: <String, dynamic>{if (adminId != null) 'admin_id': adminId});

  Future<List<AdministratorModel>> filterByLocation(Json filters) =>
      fetchList(Endpoints.administratorsFilterLocation, AdministratorModel.fromJson, data: <String, dynamic>{...filters});

  Future<String> changeStatus(int id, bool isActive) => send(
      Endpoints.administratorsChangeStatus,
      <String, dynamic>{'admin_id': id, 'is_active': isActive});
}
