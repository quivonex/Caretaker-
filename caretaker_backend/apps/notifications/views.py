from django.shortcuts import get_object_or_404
from django.utils import timezone
from django.db.models import Q

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from rest_framework.permissions import IsAuthenticated

from apps.accounts.models import User

from .models import Notification
from .serializers import NotificationSerializer


from apps.common.params import read_id, read_text
from apps.common.pagination import paginate
def is_admin(user):
    return user.role in ["SUPER_ADMIN", "CARETAKER_ADMIN"]


def can_send_to(sender, recipient):
    if sender.role == "SUPER_ADMIN":
        return True
    if sender.role != "CARETAKER_ADMIN":
        return False
    if recipient.role == "SUPER_ADMIN":
        return True
    if recipient.role == "CARETAKER":
        from apps.caretakers.team import in_team
        return in_team(sender, recipient.id)
    if recipient.role == "CUSTOMER":
        from apps.care_requests.models import CareRequest
        from apps.equipment.models import EquipmentRequest
        return (
            CareRequest.objects.filter(customer=recipient,
                                       handled_by=sender).exists()
            or EquipmentRequest.objects.filter(
                customer=recipient, item__owner=sender).exists()
        )
    return False


def team_recipient_ids(user):
    if user.role == "SUPER_ADMIN":
        return None
    from apps.caretakers.team import team_user_ids
    ids = set(team_user_ids(user))
    ids.update(User.objects.filter(role="SUPER_ADMIN", is_active=True)
               .values_list("id", flat=True))
    ids.update(User.objects.filter(role="CUSTOMER").filter(
        Q(care_requests__handled_by=user)
        | Q(equipment_requests__item__owner=user)
    ).values_list("id", flat=True))
    return ids


# 1. Send Notification - Admin
class SendNotificationAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can send notifications."
            }, status=status.HTTP_403_FORBIDDEN)

        recipient_id = read_id(request.data, "recipient_id")
        title = read_text(request.data, "title", max_length=200)
        message = read_text(request.data, "message")

        if not recipient_id or not title or not message:
            return Response({
                "success": False,
                "message": "recipient_id, title and message are required."
            }, status=status.HTTP_400_BAD_REQUEST)

        recipient = get_object_or_404(
            User,
            id=recipient_id,
            is_active=True
        )
        if not can_send_to(request.user, recipient):
            return Response({"success": False,
                             "message": "This recipient is not in your team."},
                            status=status.HTTP_403_FORBIDDEN)

        notification_type = request.data.get(
            "notification_type", "GENERAL"
        ).upper()

        valid_types = [
            "CARE_REQUEST", "ASSIGNMENT", "ATTENDANCE",
            "PAYMENT", "SUBSCRIPTION", "COMPLAINT",
            "RATING", "SYSTEM", "GENERAL"
        ]

        if notification_type not in valid_types:
            return Response({
                "success": False,
                "message": "Invalid notification type."
            }, status=status.HTTP_400_BAD_REQUEST)

        notification = Notification.objects.create(
            recipient=recipient,
            title=title,
            message=message,
            notification_type=notification_type,
            reference_id=read_id(request.data, "reference_id") or None,
            action_url=read_text(request.data, "action_url", required=False,
                                 max_length=500) or None,
            sent_by=request.user
        )

        return Response({
            "success": True,
            "message": "Notification sent successfully.",
            "data": NotificationSerializer(notification).data
        }, status=status.HTTP_201_CREATED)


# 2. My Notifications
class MyNotificationsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        notifications = Notification.objects.select_related(
            "recipient", "sent_by",
        ).filter(
            recipient=request.user,
            is_active=True
        )
        notifications, total = paginate(request, notifications)

        return Response({
            "success": True,
            "count": total,
            "unread_count": notifications.filter(
                is_read=False
            ).count(),
            "data": NotificationSerializer(
                notifications, many=True
            ).data
        })


# 3. Notification Detail
class NotificationDetailAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        notification_id = read_id(request.query_params, "notification_id")

        if not notification_id:
            return Response({
                "success": False,
                "message": "notification_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        notification = get_object_or_404(
            Notification,
            id=notification_id,
            recipient=request.user,
            is_active=True
        )

        return Response({
            "success": True,
            "data": NotificationSerializer(notification).data
        })


# 4. Mark as Read
class MarkNotificationReadAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        notification_id = read_id(request.data, "notification_id")

        if not notification_id:
            return Response({
                "success": False,
                "message": "notification_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        notification = get_object_or_404(
            Notification,
            id=notification_id,
            recipient=request.user,
            is_active=True
        )

        notification.is_read = True
        notification.read_at = timezone.now()
        notification.save(update_fields=["is_read", "read_at"])

        return Response({
            "success": True,
            "message": "Notification marked as read."
        })


# 5. Mark All as Read
class MarkAllNotificationsReadAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        notifications = Notification.objects.filter(
            recipient=request.user,
            is_active=True,
            is_read=False
        )

        count = notifications.update(
            is_read=True,
            read_at=timezone.now()
        )

        return Response({
            "success": True,
            "message": "All notifications marked as read.",
            "updated_count": count
        })


# 6. Unread Notifications
class UnreadNotificationsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        notifications = Notification.objects.filter(
            recipient=request.user,
            is_active=True,
            is_read=False
        )

        return Response({
            "success": True,
            "count": notifications.count(),
            "data": NotificationSerializer(
                notifications, many=True
            ).data
        })


# 7. Delete Notification
class DeleteNotificationAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        notification_id = read_id(request.data, "notification_id")

        if not notification_id:
            return Response({
                "success": False,
                "message": "notification_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        notification = get_object_or_404(
            Notification,
            id=notification_id,
            recipient=request.user,
            is_active=True
        )

        notification.is_active = False
        notification.save(update_fields=["is_active"])

        return Response({
            "success": True,
            "message": "Notification deleted successfully."
        })


# 8. Delete All Notifications
class DeleteAllNotificationsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        notifications = Notification.objects.filter(
            recipient=request.user,
            is_active=True
        )

        count = notifications.update(is_active=False)

        return Response({
            "success": True,
            "message": "All notifications deleted successfully.",
            "deleted_count": count
        })


# 9. Filter Notifications by Type
class FilterNotificationsByTypeAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        notification_type = request.query_params.get(
            "notification_type"
        )

        notifications = Notification.objects.filter(
            recipient=request.user,
            is_active=True
        )

        if notification_type:
            notifications = notifications.filter(
                notification_type=notification_type.upper()
            )

        return Response({
            "success": True,
            "count": notifications.count(),
            "data": NotificationSerializer(
                notifications, many=True
            ).data
        })


# 10. Notification Dashboard - Admin
class NotificationDashboardAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can view notification dashboard."
            }, status=status.HTTP_403_FORBIDDEN)

        notifications = Notification.objects.filter(is_active=True)
        if request.user.role == "CARETAKER_ADMIN":
            notifications = notifications.filter(
                recipient_id__in=team_recipient_ids(request.user))

        return Response({
            "success": True,
            "total_notifications": notifications.count(),
            "read_count": notifications.filter(is_read=True).count(),
            "unread_count": notifications.filter(is_read=False).count(),
            "by_type": {
                item["notification_type"]: item["total"]
                for item in notifications.values(
                    "notification_type"
                ).annotate(total=__import__(
                    "django.db.models", fromlist=["Count"]
                ).Count("id"))
            }
        })
