from rest_framework import serializers
from .models import Notification


class NotificationSerializer(serializers.ModelSerializer):

    recipient_email = serializers.CharField(
        source="recipient.email",
        read_only=True
    )

    sent_by_email = serializers.CharField(
        source="sent_by.email",
        read_only=True,
        allow_null=True
    )

    class Meta:
        model = Notification
        fields = "__all__"

        read_only_fields = [
            "id",
            "recipient",
            "sent_by",
            "is_read",
            "read_at",
            "is_active",
            "created_at",
        ]