import '../api/api_endpoints.dart';
import '../models/ai_assistant/chat_models.dart';
import '../models/response/dashboard_responses.dart';
import '../models/request/ai_assistant_requests.dart';
import 'base_service.dart';

class AiAssistantService extends BaseService {
  const AiAssistantService(super.api);

  Future<ChatSessionModel> createSession(String? title) => fetchOne(
      Endpoints.aiAssistantCreateSession, ChatSessionModel.fromJson,
      data: <String, dynamic>{if (title != null) 'title': title});

  Future<List<ChatSessionModel>> sessions() =>
      fetchList(Endpoints.aiAssistantMySessions, ChatSessionModel.fromJson);

  Future<List<ChatMessageModel>> history(int sessionId) =>
      fetchList(Endpoints.aiAssistantChatHistory, ChatMessageModel.fromJson, data: <String, dynamic>{'session_id': sessionId});

  Future<String> sendMessage(ChatSendRequest request) =>
      send(Endpoints.aiAssistantSendMessage, request.toJson());

  Future<String> feedback(ChatFeedbackRequest request) =>
      send(Endpoints.aiAssistantFeedback, request.toJson());

  Future<String> rename(int id, String title) => send(
      Endpoints.aiAssistantRenameSession,
      <String, dynamic>{'session_id': id, 'title': title});

  Future<String> close(int id) =>
      send(Endpoints.aiAssistantCloseSession, <String, dynamic>{'session_id': id});

  Future<String> delete(int id) =>
      send(Endpoints.aiAssistantDeleteSession, <String, dynamic>{'session_id': id});

  Future<AiDashboard> dashboard() =>
      fetchOne(Endpoints.aiAssistantDashboard, AiDashboard.fromJson);

  /// Floating help chat: one question, one answer (a session is kept on the server).
  Future<AssistantReply> ask(String message, {int? sessionId}) => fetchOne(
      Endpoints.aiAssistantAsk, AssistantReply.fromJson,
      data: <String, dynamic>{
        'message': message,
        if (sessionId != null) 'session_id': sessionId,
      });

  /// Greeting and first suggestions for the signed in role.
  Future<AssistantReply> welcome() =>
      fetchOne(Endpoints.aiAssistantWelcome, AssistantReply.fromJson);
}
