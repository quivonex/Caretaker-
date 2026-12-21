from django.urls import path

from .views import (
    CreateChatSessionAPIView,
    SendChatMessageAPIView,
    MyChatSessionsAPIView,
    ChatHistoryAPIView,
    ChatSessionDetailAPIView,
    RenameChatSessionAPIView,
    CloseChatSessionAPIView,
    ChatMessageFeedbackAPIView,
    DeleteChatSessionAPIView,
    AIAssistantDashboardAPIView,
    AskAssistantAPIView,
    AssistantWelcomeAPIView,
)

urlpatterns = [
    path("create-session/", CreateChatSessionAPIView.as_view()),
    path("send-message/", SendChatMessageAPIView.as_view()),
    path("my-sessions/", MyChatSessionsAPIView.as_view()),
    path("chat-history/", ChatHistoryAPIView.as_view()),
    path("session-detail/", ChatSessionDetailAPIView.as_view()),
    path("rename-session/", RenameChatSessionAPIView.as_view()),
    path("close-session/", CloseChatSessionAPIView.as_view()),
    path("feedback/", ChatMessageFeedbackAPIView.as_view()),
    path("delete-session/", DeleteChatSessionAPIView.as_view()),
    path("dashboard/", AIAssistantDashboardAPIView.as_view()),
    path("ask/", AskAssistantAPIView.as_view()),
    path("welcome/", AssistantWelcomeAPIView.as_view()),
]