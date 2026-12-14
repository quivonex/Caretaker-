// Response models. Field names follow the backend serializers.
import '../../utils/json.dart';
import '../base_model.dart';

class NotificationModel extends BaseModel {
  const NotificationModel({
    required int id,
    required this.recipientEmail,
    this.sentByEmail,
    required this.title,
    required this.message,
    this.notificationType,
    this.referenceId,
    this.actionUrl,
    required this.isRead,
    this.readAt,
    required this.isActive,
    required this.createdAt,
    required this.recipient,
    this.sentBy,
  }) : super(id);

  final String recipientEmail;
  final String? sentByEmail;
  final String title;
  final String message;
  final String? notificationType;
  final int? referenceId;
  final String? actionUrl;
  final bool isRead;
  final String? readAt;
  final bool isActive;
  final String createdAt;
  final int recipient;
  final int? sentBy;

  factory NotificationModel.fromJson(Json j) => NotificationModel(
        id: asInt(j['id']),
        recipientEmail: asString(j['recipient_email']),
        sentByEmail: asStringOrNull(j['sent_by_email']),
        title: asString(j['title']),
        message: asString(j['message']),
        notificationType: asStringOrNull(j['notification_type']),
        referenceId: asIntOrNull(j['reference_id']),
        actionUrl: asStringOrNull(j['action_url']),
        isRead: asBool(j['is_read']),
        readAt: asStringOrNull(j['read_at']),
        isActive: asBool(j['is_active']),
        createdAt: asString(j['created_at']),
        recipient: asInt(j['recipient']),
        sentBy: asIntOrNull(j['sent_by']),
      );
}
