import '../api/api_endpoints.dart';
import '../api/upload_file.dart';
import '../models/documents/document_model.dart';
import '../models/request/document_requests.dart';
import 'base_service.dart';

class DocumentService extends BaseService {
  const DocumentService(super.api);

  Future<String> upload(DocumentUploadRequest request, UploadFile file) async =>
      (await api.call(Endpoints.documentsUpload,
              data: request.toJson(), file: file, fileField: 'document_file'))
          .message ??
      'Uploaded';

  Future<String> update(DocumentUpdateRequest request, [UploadFile? file]) async =>
      (await api.call(Endpoints.documentsUpdate,
              data: request.toJson(), file: file, fileField: 'document_file'))
          .message ??
      'Saved';

  Future<List<DocumentModel>> mine() =>
      fetchList(Endpoints.documentsMyList, DocumentModel.fromJson);

  Future<List<DocumentModel>> all() =>
      fetchList(Endpoints.documentsAllList, DocumentModel.fromJson);

  /// Admin: documents of one user (a caretaker of the team).
  Future<List<DocumentModel>> forUser(int userId) => fetchList(
      Endpoints.documentsAllList, DocumentModel.fromJson,
      query: <String, dynamic>{'user_id': userId});

  Future<String> delete(int id) =>
      send(Endpoints.documentsDelete, <String, dynamic>{'document_id': id});

  Future<String> approve(DocumentModerateRequest request) =>
      send(Endpoints.documentsApprove, request.toJson());

  Future<String> reject(DocumentModerateRequest request) =>
      send(Endpoints.documentsReject, request.toJson());

  Future<List<DocumentModel>> byType(String type) =>
      fetchList(Endpoints.documentsFilterType, DocumentModel.fromJson, query: <String, dynamic>{'document_type': type});

  Future<List<DocumentModel>> byStatus(String status) =>
      fetchList(Endpoints.documentsFilterStatus, DocumentModel.fromJson, query: <String, dynamic>{'status': status});
}
