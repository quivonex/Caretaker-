from rest_framework import serializers
from .models import ServiceTracking


class ServiceTrackingSerializer(serializers.ModelSerializer):

    caretaker_email = serializers.EmailField(
        source="caretaker.email",
        read_only=True
    )

    assignment_id = serializers.IntegerField(
        source="assignment.id",
        read_only=True
    )

    class Meta:
        model = ServiceTracking

        fields = [
            "id",
            "assignment",
            "assignment_id",
            "caretaker",
            "caretaker_email",
            "service_date",
            "status",
            "started_at",
            "ended_at",
            "duration_minutes",
            "start_location",
            "end_location",
            "notes",
            "created_at",
            "updated_at",
        ]

        read_only_fields = [
            "id",
            "assignment",
            "caretaker",
            "status",
            "started_at",
            "ended_at",
            "duration_minutes",
            "created_at",
            "updated_at",
        ]