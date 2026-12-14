import '../api/api_endpoints.dart';
import '../models/ratings/rating_model.dart';
import '../models/response/dashboard_responses.dart';
import '../models/request/rating_requests.dart';
import 'base_service.dart';

class RatingService extends BaseService {
  const RatingService(super.api);

  Future<String> create(RatingCreateRequest request) =>
      send(Endpoints.ratingsCreate, request.toJson());

  Future<List<RatingModel>> mine() =>
      fetchList(Endpoints.ratingsMyList, RatingModel.fromJson);

  Future<List<RatingModel>> all() =>
      fetchList(Endpoints.ratingsAllList, RatingModel.fromJson);

  Future<String> update(RatingUpdateRequest request) =>
      send(Endpoints.ratingsUpdate, request.toJson());

  Future<String> delete(int id) =>
      send(Endpoints.ratingsDelete, <String, dynamic>{'rating_id': id});

  Future<String> approve(RatingModerateRequest request) =>
      send(Endpoints.ratingsApprove, request.toJson());

  Future<String> reject(RatingModerateRequest request) =>
      send(Endpoints.ratingsReject, request.toJson());

  Future<List<RatingModel>> receivedByMe() =>
      fetchList(Endpoints.ratingsCaretakerList, RatingModel.fromJson);

  Future<CaretakerRatingSummary> caretakerSummary(int userId) async {
    final response = await api.call(Endpoints.ratingsCaretakerSummary,
        query: <String, dynamic>{'caretaker_id': userId});
    return CaretakerRatingSummary.fromJson(response.raw);
  }
}
