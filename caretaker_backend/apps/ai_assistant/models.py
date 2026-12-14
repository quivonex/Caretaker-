from django.db import models
from django.conf import settings


class ChatSession(models.Model):

    STATUS_CHOICES = [
        ("ACTIVE", "Active"),
        ("CLOSED", "Closed"),
    ]

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="ai_chat_sessions"
    )

    title = models.CharField(
        max_length=200,
        default="New Conversation"
    )

    status = models.CharField(
        max_length=20,
        choices=STATUS_CHOICES,
        default="ACTIVE"
    )

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "ai_chat_sessions"
        ordering = ["-updated_at"]

    def __str__(self):
        return f"{self.user.email} - {self.title}"


class ChatMessage(models.Model):

    SENDER_CHOICES = [
        ("USER", "User"),
        ("ASSISTANT", "Assistant"),
    ]

    FEEDBACK_CHOICES = [
        ("LIKE", "Like"),
        ("DISLIKE", "Dislike"),
        ("NONE", "None"),
    ]

    session = models.ForeignKey(
        ChatSession,
        on_delete=models.CASCADE,
        related_name="messages"
    )

    sender = models.CharField(
        max_length=20,
        choices=SENDER_CHOICES
    )

    message = models.TextField()

    feedback = models.CharField(
        max_length=10,
        choices=FEEDBACK_CHOICES,
        default="NONE"
    )

    feedback_comment = models.TextField(
        blank=True,
        null=True
    )

    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = "ai_chat_messages"
        ordering = ["created_at"]

    def __str__(self):
        return f"{self.sender} - Session {self.session_id}"