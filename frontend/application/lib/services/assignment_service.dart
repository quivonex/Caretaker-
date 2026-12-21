import '../api/api_endpoints.dart';
import '../models/assignments/assignment_model.dart';
import '../models/assignments/caretaker_candidate.dart';
import '../models/request/assignment_requests.dart';
import 'base_service.dart';

class AssignmentService extends BaseService {
  const AssignmentService(super.api);

  Future<List<AssignmentModel>> mine() =>
      fetchList(Endpoints.assignmentsMyList, AssignmentModel.fromJson);

  /// Customer: caretaker visits for my own care requests.
  Future<List<AssignmentModel>> forCustomer() =>
      fetchList(Endpoints.assignmentsCustomerList, AssignmentModel.fromJson);

  Future<List<AssignmentModel>> all() =>
      fetchList(Endpoints.assignmentsAllList, AssignmentModel.fromJson);

  Future<String> create(AssignmentCreateRequest request) =>
      send(Endpoints.assignmentsCreate, request.toJson());

  /// Caretakers for a request, nearest first; busy ones cannot be picked.
  Future<CaretakerCandidates> candidates(int careRequestId) => fetchOne(
      Endpoints.assignmentsCaretakerCandidates,
      CaretakerCandidates.fromJson,
      data: <String, dynamic>{'care_request': careRequestId});

  Future<String> update(AssignmentUpdateRequest request) =>
      send(Endpoints.assignmentsUpdate, request.toJson());

  Future<String> delete(int id) =>
      send(Endpoints.assignmentsDelete, <String, dynamic>{'assignment_id': id});

  Future<String> accept(AssignmentResponseRequest request) =>
      send(Endpoints.assignmentsAccept, request.toJson());

  Future<String> reject(AssignmentResponseRequest request) =>
      send(Endpoints.assignmentsReject, request.toJson());

  Future<List<AssignmentModel>> byCaretaker(int userId) =>
      fetchList(Endpoints.assignmentsFilterCaretaker, AssignmentModel.fromJson, data: <String, dynamic>{'caretaker_id': userId});

  Future<List<AssignmentModel>> byStatus(String status) =>
      fetchList(Endpoints.assignmentsFilterStatus, AssignmentModel.fromJson, data: <String, dynamic>{'status': status});
}
