from django.contrib import admin
from .models import AuditLog


@admin.register(AuditLog)
class AuditLogAdmin(admin.ModelAdmin):

    list_display = (
        "id",
        "user",
        "action",
        "module",
        "object_id",
        "ip_address",
        "created_at",
    )

    list_filter = (
        "action",
        "module",
        "created_at",
    )

    search_fields = (
        "user__email",
        "description",
        "object_id",
        "endpoint",
    )

    readonly_fields = (
        "user",
        "action",
        "module",
        "object_id",
        "description",
        "old_data",
        "new_data",
        "ip_address",
        "request_method",
        "endpoint",
        "user_agent",
        "created_at",
    )

    def has_add_permission(self, request):
        return False

    def has_change_permission(self, request, obj=None):
        return False

    def has_delete_permission(self, request, obj=None):
        return False