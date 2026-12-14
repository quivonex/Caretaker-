import '../api/api_endpoints.dart';
import '../models/availability/availability_model.dart';
import '../models/request/availability_requests.dart';
import 'base_service.dart';

class AvailabilityService extends BaseService {
  const AvailabilityService(super.api);

  Future<List<AvailabilityModel>> mine() =>
      fetchList(Endpoints.availabilityMyList, AvailabilityModel.fromJson);

  Future<List<AvailabilityModel>> all() =>
      fetchList(Endpoints.availabilityAllList, AvailabilityModel.fromJson);

  Future<String> create(AvailabilityCreateRequest request) =>
      send(Endpoints.availabilityCreate, request.toJson());

  Future<String> update(AvailabilityUpdateRequest request) =>
      send(Endpoints.availabilityUpdate, request.toJson());

  Future<String> delete(int id) =>
      send(Endpoints.availabilityDelete, <String, dynamic>{'availability_id': id});

  Future<String> changeStatus(int id, bool isAvailable) => send(
      Endpoints.availabilityChangeStatus,
      <String, dynamic>{'availability_id': id, 'is_available': isAvailable});

  Future<List<AvailabilityModel>> byCaretaker(int userId) =>
      fetchList(Endpoints.availabilityFilterCaretaker, AvailabilityModel.fromJson, data: <String, dynamic>{'caretaker_id': userId});

  Future<List<AvailabilityModel>> byDay(String day) =>
      fetchList(Endpoints.availabilityFilterDay, AvailabilityModel.fromJson, data: <String, dynamic>{'day': day});
}
