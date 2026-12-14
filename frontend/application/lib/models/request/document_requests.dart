// Request bodies. Keys match the backend serializers exactly.
import '../../utils/json.dart';
import 'api_request.dart';

class DocumentUploadRequest extends ApiRequest {
  const DocumentUploadRequest({
    required this.user,
    required this.documentType,
    required this.title,
    this.description,
    this.userId,
  });

  final int user;
  final String documentType;
  final String title;
  final String? description;
  final int? userId;

  /// Builds the request from form values keyed by backend field name.
  factory DocumentUploadRequest.fromForm(Json v) => DocumentUploadRequest(
        user: asInt(v['user']),
        documentType: asString(v['document_type']),
        title: asString(v['title']),
        description: v['description']?.toString(),
        userId: asIntOrNull(v['user_id']),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'user': user,
        'document_type': documentType,
        'title': title,
        'description': description,
        'user_id': userId,
      });
}

class DocumentUpdateRequest extends ApiRequest {
  const DocumentUpdateRequest({
    required this.documentId,
    this.title,
    this.description,
    this.documentType,
  });

  final int documentId;
  final String? title;
  final String? description;
  final String? documentType;

  /// Builds the request from form values keyed by backend field name.
  factory DocumentUpdateRequest.fromForm(Json v) => DocumentUpdateRequest(
        documentId: asInt(v['document_id']),
        title: v['title']?.toString(),
        description: v['description']?.toString(),
        documentType: v['document_type']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'document_id': documentId,
        'title': title,
        'description': description,
        'document_type': documentType,
      });
}

class DocumentModerateRequest extends ApiRequest {
  const DocumentModerateRequest({
    required this.documentId,
    this.adminRemarks,
  });

  final int documentId;
  final String? adminRemarks;

  /// Builds the request from form values keyed by backend field name.
  factory DocumentModerateRequest.fromForm(Json v) => DocumentModerateRequest(
        documentId: asInt(v['document_id']),
        adminRemarks: v['admin_remarks']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'document_id': documentId,
        'admin_remarks': adminRemarks,
      });
}
