// Response models. Field names follow the backend serializers.
import '../../utils/json.dart';
import '../base_model.dart';

class AuditLogModel extends BaseModel {
  const AuditLogModel({
    required int id,
    this.userEmail,
    required this.action,
    required this.module,
    this.objectId,
    required this.description,
    this.oldData,
    this.newData,
    this.ipAddress,
    this.requestMethod,
    this.endpoint,
    this.userAgent,
    required this.createdAt,
    this.user,
  }) : super(id);

  final String? userEmail;
  final String action;
  final String module;
  final String? objectId;
  final String description;
  final dynamic oldData;
  final dynamic newData;
  final String? ipAddress;
  final String? requestMethod;
  final String? endpoint;
  final String? userAgent;
  final String createdAt;
  final int? user;

  factory AuditLogModel.fromJson(Json j) => AuditLogModel(
        id: asInt(j['id']),
        userEmail: asStringOrNull(j['user_email']),
        action: asString(j['action']),
        module: asString(j['module']),
        objectId: asStringOrNull(j['object_id']),
        description: asString(j['description']),
        oldData: j['old_data'],
        newData: j['new_data'],
        ipAddress: asStringOrNull(j['ip_address']),
        requestMethod: asStringOrNull(j['request_method']),
        endpoint: asStringOrNull(j['endpoint']),
        userAgent: asStringOrNull(j['user_agent']),
        createdAt: asString(j['created_at']),
        user: asIntOrNull(j['user']),
      );
}
