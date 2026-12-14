from rest_framework import serializers
from .models import Rating


class RatingSerializer(serializers.ModelSerializer):

    customer_email = serializers.CharField(
        source="customer.email",
        read_only=True
    )

    caretaker_email = serializers.CharField(
        source="caretaker.email",
        read_only=True
    )

    moderated_by_email = serializers.CharField(
        source="moderated_by.email",
        read_only=True
    )

    class Meta:
        model = Rating
        fields = "__all__"

        read_only_fields = [
            "id",
            "customer",
            "caretaker",
            "assignment",
            "is_approved",
            "admin_response",
            "moderated_by",
            "moderated_at",
            "is_active",
            "created_at",
            "updated_at",
        ]