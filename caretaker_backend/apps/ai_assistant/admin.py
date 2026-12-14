from django.contrib import admin
from .models import ChatSession, ChatMessage


class ChatMessageInline(admin.TabularInline):
    model = ChatMessage
    extra = 0
    readonly_fields = (
        "sender",
        "message",
        "feedback",
        "feedback_comment",
        "created_at",
    )
    can_delete = False


@admin.register(ChatSession)
class ChatSessionAdmin(admin.ModelAdmin):

    list_display = (
        "id",
        "user",
        "title",
        "status",
        "created_at",
        "updated_at",
    )

    list_filter = (
        "status",
        "created_at",
    )

    search_fields = (
        "user__email",
        "title",
    )

    readonly_fields = (
        "user",
        "created_at",
        "updated_at",
    )

    inlines = [ChatMessageInline]


@admin.register(ChatMessage)
class ChatMessageAdmin(admin.ModelAdmin):

    list_display = (
        "id",
        "session",
        "sender",
        "feedback",
        "created_at",
    )

    list_filter = (
        "sender",
        "feedback",
        "created_at",
    )

    search_fields = (
        "message",
        "session__user__email",
    )

    readonly_fields = (
        "session",
        "sender",
        "message",
        "feedback",
        "feedback_comment",
        "created_at",
    )