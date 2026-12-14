// Response models. Field names follow the backend serializers.
import '../../utils/json.dart';
import '../base_model.dart';

class DocumentModel extends BaseModel {
  const DocumentModel({
    required int id,
    required this.userEmail,
    this.uploadedByEmail,
    this.verifiedByEmail,
    required this.documentType,
    required this.title,
    required this.documentFile,
    this.description,
    required this.status,
    this.adminRemarks,
    this.verifiedAt,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    required this.uploadedBy,
    required this.user,
    this.verifiedBy,
  }) : super(id);

  final String userEmail;
  final String? uploadedByEmail;
  final String? verifiedByEmail;
  final String documentType;
  final String title;
  final String documentFile;
  final String? description;
  final String status;
  final String? adminRemarks;
  final String? verifiedAt;
  final bool isActive;
  final String createdAt;
  final String updatedAt;
  final int uploadedBy;
  final int user;
  final int? verifiedBy;

  factory DocumentModel.fromJson(Json j) => DocumentModel(
        id: asInt(j['id']),
        userEmail: asString(j['user_email']),
        uploadedByEmail: asStringOrNull(j['uploaded_by_email']),
        verifiedByEmail: asStringOrNull(j['verified_by_email']),
        documentType: asString(j['document_type']),
        title: asString(j['title']),
        documentFile: asString(j['document_file']),
        description: asStringOrNull(j['description']),
        status: asString(j['status']),
        adminRemarks: asStringOrNull(j['admin_remarks']),
        verifiedAt: asStringOrNull(j['verified_at']),
        isActive: asBool(j['is_active']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
        uploadedBy: asInt(j['uploaded_by']),
        user: asInt(j['user']),
        verifiedBy: asIntOrNull(j['verified_by']),
      );
}
