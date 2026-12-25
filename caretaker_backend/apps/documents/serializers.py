from rest_framework import serializers
from apps.common.media import sign_file_data
from apps.common.uploads import UploadValidationError, validate_upload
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

    def validate_document_file(self, value):
        try:
            return validate_upload(value, "document")
        except UploadValidationError as exc:
            raise serializers.ValidationError(str(exc)) from exc

    def to_representation(self, instance):
        data = super().to_representation(instance)
        return sign_file_data(data, instance, ["document_file"])

    class Meta:
        model = Document
        fields = "__all__"

        read_only_fields = [
            "id",
            "user",
            "uploaded_by",
            "status",
            "admin_remarks",
            "verified_by",
            "verified_at",
            "is_active",
            "created_at",
            "updated_at",
        ]