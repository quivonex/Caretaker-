from rest_framework import serializers
from .models import Document


class DocumentSerializer(serializers.ModelSerializer):

    user_email = serializers.EmailField(
        source="user.email",
        read_only=True
    )

    uploaded_by_email = serializers.EmailField(
        source="uploaded_by.email",
        read_only=True
    )

    verified_by_email = serializers.EmailField(
        source="verified_by.email",
        read_only=True
    )

    class Meta:
        model = Document
        fields = "__all__"

        read_only_fields = [
            "id",
            "uploaded_by",
            "status",
            "admin_remarks",
            "verified_by",
            "verified_at",
            "is_active",
            "created_at",
            "updated_at",
        ]