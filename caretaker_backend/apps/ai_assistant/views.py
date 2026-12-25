from django.db.models import Count, Q
from django.utils import timezone

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from rest_framework import status

from .models import ChatSession, ChatMessage
from .serializers import ChatSessionSerializer, ChatMessageSerializer


from apps.common.params import read_id, read_text
def is_admin(user):
    return user.role in ["SUPER_ADMIN", "CARETAKER_ADMIN"]


def team_scope_ids(user):
    if user.role == "SUPER_ADMIN":
        return None
    from apps.accounts.models import User
    from apps.caretakers.team import team_user_ids
    ids = set(team_user_ids(user))
    ids.update(User.objects.filter(role="SUPER_ADMIN", is_active=True)
               .values_list("id", flat=True))
    ids.update(User.objects.filter(role="CUSTOMER").filter(
        Q(care_requests__handled_by=user)
        | Q(equipment_requests__item__owner=user)
    ).values_list("id", flat=True))
    return ids


from . import knowledge, llm


def build_reply(user, message, session=None):
    """Built-in help answer, written by Claude when the optional LLM is on."""
    result = knowledge.answer(message, user.role)
    history = []
    if session is not None:
        history = list(
            session.messages.order_by("-created_at").values("sender", "message")[:10]
        )[::-1]
    text = llm.reply(message, user.role, history, user.get_full_name())
    if text:
        result["reply"] = text
        result["source"] = "llm"
    else:
        result["source"] = "knowledge"
    return result


def get_assistant_reply(message, role="CUSTOMER"):
    return knowledge.answer(message, role)["reply"]


# 1. Create Chat Session
class CreateChatSessionAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        title = read_text(request.data, "title", required=False,
                          max_length=200) or "New Conversation"

        session = ChatSession.objects.create(
            user=request.user,
            title=title
        )

        return Response({
            "success": True,
            "message": "Chat session created successfully.",
            "data": ChatSessionSerializer(session).data
        }, status=status.HTTP_201_CREATED)


# 2. Send Message
class SendChatMessageAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        session_id = read_id(request.data, "session_id", required=False)
        message = read_text(request.data, "message")

        if not session_id or not message:
            return Response({
                "success": False,
                "message": "session_id and message are required."
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            session = ChatSession.objects.get(
                id=session_id,
                user=request.user
            )
        except ChatSession.DoesNotExist:
            return Response({
                "success": False,
                "message": "Chat session not found."
            }, status=status.HTTP_404_NOT_FOUND)

        if session.status != "ACTIVE":
            return Response({
                "success": False,
                "message": "This chat session is closed."
            }, status=status.HTTP_400_BAD_REQUEST)

        message = str(message).strip()

        if not message:
            return Response({
                "success": False,
                "message": "Message cannot be empty."
            }, status=status.HTTP_400_BAD_REQUEST)

        if len(message) > 5000:
            return Response({
                "success": False,
                "message": "Message cannot exceed 5000 characters."
            }, status=status.HTTP_400_BAD_REQUEST)

        user_message = ChatMessage.objects.create(
            session=session,
            sender="USER",
            message=message
        )

        result = build_reply(request.user, message, session)
        assistant_reply = result["reply"]

        assistant_message = ChatMessage.objects.create(
            session=session,
            sender="ASSISTANT",
            message=assistant_reply
        )

        session.updated_at = timezone.now()
        session.save(update_fields=["updated_at"])

        return Response({
            "success": True,
            "message": "Message sent successfully.",
            "data": {
                "user_message": ChatMessageSerializer(
                    user_message
                ).data,
                "assistant_message": ChatMessageSerializer(
                    assistant_message
                ).data,
                "action": result["action"],
                "suggestions": result["suggestions"],
                "source": result["source"],
            }
        }, status=status.HTTP_201_CREATED)


# 3. My Chat Sessions
class MyChatSessionsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        sessions = ChatSession.objects.filter(
            user=request.user
        )

        return Response({
            "success": True,
            "count": sessions.count(),
            "data": ChatSessionSerializer(
                sessions, many=True
            ).data
        })


# 4. Chat History
class ChatHistoryAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        session_id = read_id(request.data, "session_id", required=False)

        try:
            session = ChatSession.objects.get(
                id=session_id,
                user=request.user
            )
        except ChatSession.DoesNotExist:
            return Response({
                "success": False,
                "message": "Chat session not found."
            }, status=status.HTTP_404_NOT_FOUND)

        messages = session.messages.all()

        return Response({
            "success": True,
            "session": ChatSessionSerializer(session).data,
            "count": messages.count(),
            "data": ChatMessageSerializer(
                messages, many=True
            ).data
        })


# 5. Chat Session Detail
class ChatSessionDetailAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        session_id = read_id(request.data, "session_id")

        try:
            session = ChatSession.objects.get(
                id=session_id,
                user=request.user
            )
        except ChatSession.DoesNotExist:
            return Response({
                "success": False,
                "message": "Chat session not found."
            }, status=status.HTTP_404_NOT_FOUND)

        return Response({
            "success": True,
            "data": ChatSessionSerializer(session).data
        })


# 6. Rename Chat Session
class RenameChatSessionAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        session_id = read_id(request.data, "session_id")
        title = request.data.get("title")

        if not session_id or not title:
            return Response({
                "success": False,
                "message": "session_id and title are required."
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            session = ChatSession.objects.get(
                id=session_id,
                user=request.user
            )
        except ChatSession.DoesNotExist:
            return Response({
                "success": False,
                "message": "Chat session not found."
            }, status=status.HTTP_404_NOT_FOUND)

        session.title = str(title).strip()[:200]
        session.save()

        return Response({
            "success": True,
            "message": "Chat session renamed successfully.",
            "data": ChatSessionSerializer(session).data
        })


# 7. Close Chat Session
class CloseChatSessionAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        session_id = read_id(request.data, "session_id")

        try:
            session = ChatSession.objects.get(
                id=session_id,
                user=request.user
            )
        except ChatSession.DoesNotExist:
            return Response({
                "success": False,
                "message": "Chat session not found."
            }, status=status.HTTP_404_NOT_FOUND)

        session.status = "CLOSED"
        session.save()

        return Response({
            "success": True,
            "message": "Chat session closed successfully.",
            "data": ChatSessionSerializer(session).data
        })


# 8. Submit Message Feedback
class ChatMessageFeedbackAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        message_id = read_id(request.data, "message_id")
        feedback = request.data.get("feedback")
        comment = request.data.get("feedback_comment", "")

        if feedback not in ["LIKE", "DISLIKE"]:
            return Response({
                "success": False,
                "message": "feedback must be LIKE or DISLIKE."
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            chat_message = ChatMessage.objects.get(
                id=message_id,
                session__user=request.user,
                sender="ASSISTANT"
            )
        except ChatMessage.DoesNotExist:
            return Response({
                "success": False,
                "message": "Assistant message not found."
            }, status=status.HTTP_404_NOT_FOUND)

        chat_message.feedback = feedback
        chat_message.feedback_comment = comment
        chat_message.save(
            update_fields=["feedback", "feedback_comment"]
        )

        return Response({
            "success": True,
            "message": "Feedback submitted successfully.",
            "data": ChatMessageSerializer(chat_message).data
        })


# 9. Delete Chat Session
class DeleteChatSessionAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        session_id = read_id(request.data, "session_id")

        try:
            session = ChatSession.objects.get(
                id=session_id,
                user=request.user
            )
        except ChatSession.DoesNotExist:
            return Response({
                "success": False,
                "message": "Chat session not found."
            }, status=status.HTTP_404_NOT_FOUND)

        session.delete()

        return Response({
            "success": True,
            "message": "Chat session and its messages deleted successfully."
        })


# 10. AI Assistant Dashboard - Admin
class AIAssistantDashboardAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can view AI dashboard."
            }, status=status.HTTP_403_FORBIDDEN)

        sessions = ChatSession.objects.all()
        messages = ChatMessage.objects.all()
        if request.user.role == "CARETAKER_ADMIN":
            ids = team_scope_ids(request.user)
            sessions = sessions.filter(user_id__in=ids)
            messages = messages.filter(session__user_id__in=ids)

        feedback_counts = {
            row["feedback"]: row["total"]
            for row in messages.filter(
                sender="ASSISTANT"
            ).values("feedback").annotate(
                total=Count("id")
            )
        }

        return Response({
            "success": True,
            "data": {
                "total_sessions": sessions.count(),
                "active_sessions": sessions.filter(
                    status="ACTIVE"
                ).count(),
                "closed_sessions": sessions.filter(
                    status="CLOSED"
                ).count(),
                "total_messages": messages.count(),
                "user_messages": messages.filter(
                    sender="USER"
                ).count(),
                "assistant_messages": messages.filter(
                    sender="ASSISTANT"
                ).count(),
                "feedback_wise_count": feedback_counts
            }
        })


# ==========================================================
# Floating chat button in the mobile app (customer, caretaker, admin)
#
#   POST /api/ai-assistant/ask/  {message, session_id?}
#   -> {session_id, reply, action: {route, label} | null, suggestions: [...]}
#   POST /api/ai-assistant/welcome/  -> greeting + suggestions for the role
# A session is created on the first question and reused afterwards.
# ==========================================================
class AskAssistantAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        message = read_text(request.data, "message", required=False) or ""
        if not message:
            return Response({"success": False, "message": "message is required."},
                            status=status.HTTP_400_BAD_REQUEST)
        if len(message) > 2000:
            return Response({"success": False,
                             "message": "Message cannot exceed 2000 characters."},
                            status=status.HTTP_400_BAD_REQUEST)

        session = None
        session_id = read_id(request.data, "session_id", required=False)
        if session_id:
            session = ChatSession.objects.filter(
                id=session_id, user=request.user, status="ACTIVE").first()
        if session is None:
            session = ChatSession.objects.create(user=request.user, title=message[:60])

        result = build_reply(request.user, message, session)
        ChatMessage.objects.create(session=session, sender="USER", message=message)
        answer = ChatMessage.objects.create(
            session=session, sender="ASSISTANT", message=result["reply"])
        session.updated_at = timezone.now()
        session.save(update_fields=["updated_at"])

        return Response({
            "success": True,
            "data": {
                "session_id": session.id,
                "message_id": answer.id,
                "reply": result["reply"],
                "action": result["action"],
                "suggestions": result["suggestions"],
                "source": result["source"],
            },
        })


class AssistantWelcomeAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        group = knowledge.role_group(request.user.role)
        name = request.user.first_name or ""
        intro = {
            knowledge.CUSTOMER: "I can guide you to book a caretaker, request instruments, "
                                "pay, and raise complaints.",
            knowledge.CARETAKER: "I can guide you to accept jobs, mark attendance, start "
                                 "and finish services, and check your payments.",
            knowledge.ADMIN: "I can guide you through requests, assignments and customers.",
        }[group]
        return Response({
            "success": True,
            "data": {
                "reply": f"Hi{(' ' + name) if name else ''}! I am your Caretaker assistant. "
                         + intro + " Ask me anything about the app.",
                "suggestions": knowledge.DEFAULT_SUGGESTIONS[group],
                "llm_enabled": llm.enabled(),
            },
        })

    get = post
