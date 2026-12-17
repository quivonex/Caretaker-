// Request bodies. Keys match the backend serializers exactly.
import '../../utils/json.dart';
import 'api_request.dart';

class NotificationSendRequest extends ApiRequest {
  const NotificationSendRequest({
    required this.recipientId,
    required this.title,
    required this.message,
    this.notificationType,
    this.referenceId,
    this.actionUrl,
  });

  final int recipientId;
  final String title;
  final String message;
  final String? notificationType;
  final int? referenceId;
  final String? actionUrl;

  /// Builds the request from form values keyed by backend field name.
  factory NotificationSendRequest.fromForm(Json v) => NotificationSendRequest(
        recipientId: asInt(v['recipient_id']),
        title: asString(v['title']),
        message: asString(v['message']),
        notificationType: v['notification_type']?.toString(),
        referenceId: asIntOrNull(v['reference_id']),
        actionUrl: v['action_url']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'recipient_id': recipientId,
        'title': title,
        'message': message,
        'notification_type': notificationType,
        'reference_id': referenceId,
        'action_url': actionUrl,
      });
}
