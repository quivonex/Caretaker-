import '../api/api_endpoints.dart';
import '../api/upload_file.dart';
import '../models/caretakers/caretaker_model.dart';
import '../models/request/caretaker_requests.dart';
import '../utils/json.dart';
import 'base_service.dart';

class CaretakerService extends BaseService {
  const CaretakerService(super.api);

  Future<List<CaretakerModel>> caretakers() =>
      fetchList(Endpoints.caretakersList, CaretakerModel.fromJson);

  Future<List<CaretakerModel>> search(String text) =>
      fetchList(Endpoints.caretakersSearch, CaretakerModel.fromJson, data: <String, dynamic>{'search': text});

  Future<List<CaretakerModel>> filterByLocation(Json filters) =>
      fetchList(Endpoints.caretakersFilterLocation, CaretakerModel.fromJson, data: <String, dynamic>{...filters});

  Future<CaretakerModel> detail(int id) =>
      fetchOne(Endpoints.caretakersDetail, CaretakerModel.fromJson, data: <String, dynamic>{'caretaker_id': id});

  Future<CaretakerModel> myProfile() =>
      fetchOne(Endpoints.caretakersMyProfile, CaretakerModel.fromJson);

  Future<String> create(CaretakerCreateRequest request, [UploadFile? photo]) =>
      _save(Endpoints.caretakersCreate, request.toJson(), photo);

  Future<String> update(CaretakerUpdateRequest request, [UploadFile? photo]) =>
      _save(Endpoints.caretakersUpdate, request.toJson(), photo);

  Future<String> updateMyProfile(MyProfileUpdateRequest request,
          [UploadFile? photo]) =>
      _save(Endpoints.caretakersMyProfileUpdate, request.toJson(), photo);

  Future<String> delete(int id) =>
      send(Endpoints.caretakersDelete, <String, dynamic>{'caretaker_id': id});

  Future<String> verify(int id, String status) => send(
      Endpoints.caretakersVerification,
      <String, dynamic>{'caretaker_id': id, 'verification_status': status});

  Future<String> createAccount(CaretakerAccountCreateRequest request,
          [UploadFile? photo]) =>
      _save(Endpoints.caretakersCreateAccount, request.toJson(), photo);

  Future<String> _save(ApiEndpoint endpoint, Json data, UploadFile? photo) async =>
      (await api.call(endpoint, data: data, file: photo, fileField: 'profile_photo'))
          .message ??
      'Saved';
}
