from rest_framework import serializers
from .models import ChatSession, ChatMessage


class ChatSessionSerializer(serializers.ModelSerializer):

    user_email = serializers.EmailField(
        source="user.email",
        read_only=True
    )

    class Meta:
        model = ChatSession
        fields = "__all__"

        read_only_fields = [
            "id",
            "user",
            "status",
            "created_at",
            "updated_at",
        ]


class ChatMessageSerializer(serializers.ModelSerializer):

    class Meta:
        model = ChatMessage
        fields = "__all__"

        read_only_fields = [
            "id",
            "session",
            "sender",
            "feedback",
            "feedback_comment",
            "created_at",
        ]