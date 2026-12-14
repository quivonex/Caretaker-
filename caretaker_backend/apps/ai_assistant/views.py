from django.db.models import Count
from django.utils import timezone

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from rest_framework import status

from .models import ChatSession, ChatMessage
from .serializers import ChatSessionSerializer, ChatMessageSerializer


def is_admin(user):
    return user.role in ["SUPER_ADMIN", "CARETAKER_ADMIN"]


# Basic FAQ response.
# Actual AI provider integration will be added separately.
def get_assistant_reply(message):

    text = message.lower()

    if any(word in text for word in ["caretaker", "caregiver", "नर्स"]):
        return (
            "You can search for available caretakers through the "
            "Caretaker service section. Submit a care request with "
            "your patient and service details."
        )

    if any(word in text for word in ["request", "booking", "बुकिंग"]):
        return (
            "To request a caretaker, select a service, choose the patient "
            "and address, enter your preferred date and time, and submit "
            "your care request."
        )

    if any(word in text for word in ["payment", "पैसे", "पेमेंट"]):
        return (
            "You can check your payment details in the Payments section. "
            "For a failed or pending payment, contact the Caretaker Admin."
        )

    if any(word in text for word in ["invoice", "bill", "receipt"]):
        return (
            "Your available invoices can be viewed in the Invoices section "
            "after the related payment has been successfully recorded."
        )

    if any(word in text for word in ["complaint", "समस्या", "तक्रार"]):
        return (
            "You can submit a complaint from the Complaints section. "
            "Add the subject and description so the Admin team can review it."
        )

    if any(word in text for word in ["subscription", "plan"]):
        return (
            "You can view available subscription plans in the Subscriptions "
            "section and select a plan that meets your requirements."
        )

    if any(word in text for word in ["hello", "hi", "hey", "नमस्कार"]):
        return (
            "Hello! Welcome to Caretaker ERP Assistant. "
            "How can I help you today?"
        )

    return (
        "Thank you for your question. I can help with caretaker services, "
        "care requests, payments, invoices, subscriptions and complaints. "
        "For account-specific or medical advice, please contact the "
        "Caretaker Admin or an appropriate professional."
    )


# 1. Create Chat Session
class CreateChatSessionAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        title = request.data.get(
            "title", "New Conversation"
        )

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

        session_id = request.data.get("session_id")
        message = request.data.get("message")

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

        assistant_reply = get_assistant_reply(message)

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
                ).data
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

        session_id = request.data.get("session_id")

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

        session_id = request.data.get("session_id")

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

        session_id = request.data.get("session_id")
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

        session_id = request.data.get("session_id")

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

        message_id = request.data.get("message_id")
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

        session_id = request.data.get("session_id")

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