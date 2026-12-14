from django.contrib import admin
from .models import Document


@admin.register(Document)
class DocumentAdmin(admin.ModelAdmin):

    list_display = (
        "id",
        "user",
        "document_type",
        "title",
        "status",
        "verified_by",
        "created_at",
        "is_active",
    )

    list_filter = (
        "document_type",
        "status",
        "is_active",
        "created_at",
    )

    search_fields = (
        "user__email",
        "title",
        "document_type",
    )

    readonly_fields = (
        "uploaded_by",
        "verified_by",
        "verified_at",
        "created_at",
        "updated_at",
    )