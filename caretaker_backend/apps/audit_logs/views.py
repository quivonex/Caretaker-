from django.db.models import Count
from django.utils.dateparse import parse_date

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from rest_framework import status

from .models import AuditLog
from .serializers import AuditLogSerializer


def is_admin(user):
    return user.role in ["SUPER_ADMIN", "CARETAKER_ADMIN"]


def own_logs(user, queryset):
    """Caretaker admins see their actions and those of their team."""
    if user.role != "CARETAKER_ADMIN":
        return queryset
    from apps.caretakers.team import team_user_ids
    return queryset.filter(user_id__in=[user.id, *team_user_ids(user)])


def get_client_ip(request):
    forwarded_for = request.META.get("HTTP_X_FORWARDED_FOR")

    if forwarded_for:
        return forwarded_for.split(",")[0].strip()

    return request.META.get("REMOTE_ADDR")


# 1. Create Audit Log - Admin only
# Automatic logging integration will be added separately.
class CreateAuditLogAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can create manual audit logs."
            }, status=status.HTTP_403_FORBIDDEN)

        serializer = AuditLogSerializer(data=request.data)

        if serializer.is_valid():
            log = serializer.save(
                user=request.user,
                ip_address=get_client_ip(request),
                request_method=request.method,
                endpoint=request.path,
                user_agent=request.META.get("HTTP_USER_AGENT", "")
            )

            return Response({
                "success": True,
                "message": "Audit log created successfully.",
                "data": AuditLogSerializer(log).data
            }, status=status.HTTP_201_CREATED)

        return Response({
            "success": False,
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


# 2. All Audit Logs - Admin
class AllAuditLogsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can view all audit logs."
            }, status=status.HTTP_403_FORBIDDEN)

        logs = own_logs(
            request.user,
            AuditLog.objects.select_related("user").all())

        return Response({
            "success": True,
            "count": logs.count(),
            "data": AuditLogSerializer(logs, many=True).data
        })


# 3. My Activity Logs
class MyAuditLogsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        logs = AuditLog.objects.filter(
            user=request.user
        )

        return Response({
            "success": True,
            "count": logs.count(),
            "data": AuditLogSerializer(logs, many=True).data
        })


# 4. Audit Log Detail
class AuditLogDetailAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        log_id = request.data.get("log_id")

        if not log_id:
            return Response({
                "success": False,
                "message": "log_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            log = own_logs(
                request.user,
                AuditLog.objects.select_related("user").all()).get(
                id=log_id
            )
        except AuditLog.DoesNotExist:
            return Response({
                "success": False,
                "message": "Audit log not found."
            }, status=status.HTTP_404_NOT_FOUND)

        if log.user_id != request.user.id and not is_admin(request.user):
            return Response({
                "success": False,
                "message": "You do not have permission."
            }, status=status.HTTP_403_FORBIDDEN)

        return Response({
            "success": True,
            "data": AuditLogSerializer(log).data
        })


# 5. Filter By Module
class FilterAuditLogsByModuleAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        module = request.data.get("module")

        if module not in dict(AuditLog.MODULE_CHOICES):
            return Response({
                "success": False,
                "message": "Invalid module."
            }, status=status.HTTP_400_BAD_REQUEST)

        logs = own_logs(
            request.user, AuditLog.objects.filter(module=module))

        if not is_admin(request.user):
            logs = logs.filter(user=request.user)

        return Response({
            "success": True,
            "count": logs.count(),
            "data": AuditLogSerializer(logs, many=True).data
        })


# 6. Filter By Action
class FilterAuditLogsByActionAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        action = request.data.get("action")

        if action not in dict(AuditLog.ACTION_CHOICES):
            return Response({
                "success": False,
                "message": "Invalid action."
            }, status=status.HTTP_400_BAD_REQUEST)

        logs = own_logs(
            request.user, AuditLog.objects.filter(action=action))

        if not is_admin(request.user):
            logs = logs.filter(user=request.user)

        return Response({
            "success": True,
            "count": logs.count(),
            "data": AuditLogSerializer(logs, many=True).data
        })


# 7. Filter By Date
class FilterAuditLogsByDateAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        date_from = request.data.get("date_from")
        date_to = request.data.get("date_to")

        if date_from:
            date_from = parse_date(str(date_from))

            if not date_from:
                return Response({
                    "success": False,
                    "message": "Invalid date_from. Use YYYY-MM-DD."
                }, status=status.HTTP_400_BAD_REQUEST)

        if date_to:
            date_to = parse_date(str(date_to))

            if not date_to:
                return Response({
                    "success": False,
                    "message": "Invalid date_to. Use YYYY-MM-DD."
                }, status=status.HTTP_400_BAD_REQUEST)

        if date_from and date_to and date_from > date_to:
            return Response({
                "success": False,
                "message": "date_from cannot be after date_to."
            }, status=status.HTTP_400_BAD_REQUEST)

        logs = own_logs(request.user, AuditLog.objects.all())

        if date_from:
            logs = logs.filter(created_at__date__gte=date_from)

        if date_to:
            logs = logs.filter(created_at__date__lte=date_to)

        if not is_admin(request.user):
            logs = logs.filter(user=request.user)

        return Response({
            "success": True,
            "count": logs.count(),
            "data": AuditLogSerializer(logs, many=True).data
        })


# 8. Filter By User - Admin
class FilterAuditLogsByUserAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can filter logs by user."
            }, status=status.HTTP_403_FORBIDDEN)

        user_id = request.data.get("user_id")

        if not user_id:
            return Response({
                "success": False,
                "message": "user_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        logs = own_logs(
            request.user, AuditLog.objects.filter(user_id=user_id))

        return Response({
            "success": True,
            "count": logs.count(),
            "data": AuditLogSerializer(logs, many=True).data
        })


# 9. Audit Logs Dashboard - Admin
class AuditLogsDashboardAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can view audit dashboard."
            }, status=status.HTTP_403_FORBIDDEN)

        logs = own_logs(request.user, AuditLog.objects.all())

        action_counts = {
            row["action"]: row["total"]
            for row in logs.values("action").annotate(
                total=Count("id")
            )
        }

        module_counts = {
            row["module"]: row["total"]
            for row in logs.values("module").annotate(
                total=Count("id")
            )
        }

        return Response({
            "success": True,
            "data": {
                "total_logs": logs.count(),
                "today_logs": logs.filter(
                    created_at__date=__import__(
                        "django.utils.timezone",
                        fromlist=["localdate"]
                    ).localdate()
                ).count(),
                "action_wise_count": action_counts,
                "module_wise_count": module_counts
            }
        })


# 10. Search Audit Logs
class SearchAuditLogsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        search = request.data.get("search")

        if not search:
            return Response({
                "success": False,
                "message": "search is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        logs = own_logs(request.user, AuditLog.objects.filter(
            description__icontains=search
        ) | AuditLog.objects.filter(
            object_id__icontains=search
        ))

        if not is_admin(request.user):
            logs = logs.filter(user=request.user)

        logs = logs.distinct()

        return Response({
            "success": True,
            "count": logs.count(),
            "data": AuditLogSerializer(logs, many=True).data
        })