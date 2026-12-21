// Response models. Field names follow the backend serializers.
import '../../utils/json.dart';
import '../base_model.dart';

class ChatSessionModel extends BaseModel {
  const ChatSessionModel({
    required int id,
    required this.userEmail,
    this.title,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.user,
  }) : super(id);

  final String userEmail;
  final String? title;
  final String status;
  final String createdAt;
  final String updatedAt;
  final int user;

  factory ChatSessionModel.fromJson(Json j) => ChatSessionModel(
        id: asInt(j['id']),
        userEmail: asString(j['user_email']),
        title: asStringOrNull(j['title']),
        status: asString(j['status']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
        user: asInt(j['user']),
      );
}

class ChatMessageModel extends BaseModel {
  const ChatMessageModel({
    required int id,
    required this.sender,
    required this.message,
    required this.feedback,
    this.feedbackComment,
    required this.createdAt,
    required this.session,
  }) : super(id);

  final String sender;
  final String message;
  final String feedback;
  final String? feedbackComment;
  final String createdAt;
  final int session;

  factory ChatMessageModel.fromJson(Json j) => ChatMessageModel(
        id: asInt(j['id']),
        sender: asString(j['sender']),
        message: asString(j['message']),
        feedback: asString(j['feedback']),
        feedbackComment: asStringOrNull(j['feedback_comment']),
        createdAt: asString(j['created_at']),
        session: asInt(j['session']),
      );
}


/// Answer of the floating help chat (POST /api/ai-assistant/ask/).
class AssistantReply {
  const AssistantReply({
    required this.reply,
    this.sessionId,
    this.actionRoute,
    this.actionLabel,
    this.suggestions = const [],
  });

  factory AssistantReply.fromJson(Json j) {
    final action = asJson(j['action']);
    return AssistantReply(
      reply: asString(j['reply']),
      sessionId: asIntOrNull(j['session_id']),
      actionRoute: asStringOrNull(action['route']),
      actionLabel: asStringOrNull(action['label']),
      suggestions: asStringList(j['suggestions']),
    );
  }

  final String reply;
  final int? sessionId;

  /// App screen to open from the answer, e.g. /care-requests.
  final String? actionRoute;
  final String? actionLabel;
  final List<String> suggestions;
}
