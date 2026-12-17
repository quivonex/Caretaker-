// Request bodies. Keys match the backend serializers exactly.
import '../../utils/json.dart';
import 'api_request.dart';

class ChatSendRequest extends ApiRequest {
  const ChatSendRequest({
    required this.sessionId,
    required this.message,
  });

  final int sessionId;
  final String message;

  /// Builds the request from form values keyed by backend field name.
  factory ChatSendRequest.fromForm(Json v) => ChatSendRequest(
        sessionId: asInt(v['session_id']),
        message: asString(v['message']),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'session_id': sessionId,
        'message': message,
      });
}

class ChatFeedbackRequest extends ApiRequest {
  const ChatFeedbackRequest({
    required this.messageId,
    required this.feedback,
    this.feedbackComment,
  });

  final int messageId;
  final String feedback;
  final String? feedbackComment;

  /// Builds the request from form values keyed by backend field name.
  factory ChatFeedbackRequest.fromForm(Json v) => ChatFeedbackRequest(
        messageId: asInt(v['message_id']),
        feedback: asString(v['feedback']),
        feedbackComment: v['feedback_comment']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'message_id': messageId,
        'feedback': feedback,
        'feedback_comment': feedbackComment,
      });
}
