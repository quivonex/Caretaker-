// Request bodies. Keys match the backend serializers exactly.
import '../../utils/json.dart';
import 'api_request.dart';

class AuditLogCreateRequest extends ApiRequest {
  const AuditLogCreateRequest({
    required this.action,
    required this.module,
    required this.description,
    this.objectId,
  });

  final String action;
  final String module;
  final String description;
  final String? objectId;

  /// Builds the request from form values keyed by backend field name.
  factory AuditLogCreateRequest.fromForm(Json v) => AuditLogCreateRequest(
        action: asString(v['action']),
        module: asString(v['module']),
        description: asString(v['description']),
        objectId: v['object_id']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'action': action,
        'module': module,
        'description': description,
        'object_id': objectId,
      });
}
