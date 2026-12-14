import '../api/api_endpoints.dart';
import '../models/locations/location_models.dart';
import '../models/request/location_requests.dart';
import 'base_service.dart';

class LocationService extends BaseService {
  const LocationService(super.api);

  Future<List<StateModel>> states() =>
      fetchList(Endpoints.locationsStateList, StateModel.fromJson);

  Future<String> createState(StateCreateRequest request) =>
      send(Endpoints.locationsStateCreate, request.toJson());

  Future<String> updateState(StateUpdateRequest request) =>
      send(Endpoints.locationsStateUpdate, request.toJson());

  Future<String> deleteState(int id) =>
      send(Endpoints.locationsStateDelete, <String, dynamic>{'state_id': id});

  Future<List<DistrictModel>> districts([int? stateId]) => fetchList(
      Endpoints.locationsDistrictList, DistrictModel.fromJson,
      data: <String, dynamic>{if (stateId != null) 'state_id': stateId});

  Future<String> createDistrict(DistrictCreateRequest request) =>
      send(Endpoints.locationsDistrictCreate, request.toJson());

  Future<String> updateDistrict(DistrictUpdateRequest request) =>
      send(Endpoints.locationsDistrictUpdate, request.toJson());

  Future<String> deleteDistrict(int id) =>
      send(Endpoints.locationsDistrictDelete, <String, dynamic>{'district_id': id});

  Future<List<TalukaModel>> talukas([int? districtId]) => fetchList(
      Endpoints.locationsTalukaList, TalukaModel.fromJson,
      data: <String, dynamic>{if (districtId != null) 'district_id': districtId});

  Future<String> createTaluka(TalukaCreateRequest request) =>
      send(Endpoints.locationsTalukaCreate, request.toJson());

  Future<String> updateTaluka(TalukaUpdateRequest request) =>
      send(Endpoints.locationsTalukaUpdate, request.toJson());

  Future<String> deleteTaluka(int id) =>
      send(Endpoints.locationsTalukaDelete, <String, dynamic>{'taluka_id': id});

  Future<List<VillageModel>> villages([int? talukaId]) => fetchList(
      Endpoints.locationsVillageList, VillageModel.fromJson,
      data: <String, dynamic>{if (talukaId != null) 'taluka_id': talukaId});

  Future<String> createVillage(VillageCreateRequest request) =>
      send(Endpoints.locationsVillageCreate, request.toJson());

  Future<String> updateVillage(VillageUpdateRequest request) =>
      send(Endpoints.locationsVillageUpdate, request.toJson());

  Future<String> deleteVillage(int id) =>
      send(Endpoints.locationsVillageDelete, <String, dynamic>{'village_id': id});
}
