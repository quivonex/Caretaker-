# ==========================================================
# Device token APIs (Firebase Cloud Messaging)
# Called by the mobile app and the admin panel after login
# (register) and before logout (unregister).
# ==========================================================
from rest_framework import status
from rest_framework.permissions import IsAuthenticated

from apps.common.params import read_text
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import DeviceToken


# POST /api/notifications/device/register/
# Body: { "token": "...", "platform": "ANDROID" | "IOS" | "WEB" }
class RegisterDeviceAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        token = read_text(request.data, "token", max_length=500)
        platform = read_text(request.data, "platform", required=False,
                             max_length=10) or "ANDROID"
        platform = platform.upper()

        if not token:
            return Response({
                "success": False, "message": "token is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        valid = [c[0] for c in DeviceToken.PLATFORM_CHOICES]
        if platform not in valid:
            return Response({
                "success": False,
                "message": f"platform must be one of {', '.join(valid)}."
            }, status=status.HTTP_400_BAD_REQUEST)

        # One token belongs to one device; it moves to whoever logs in.
        DeviceToken.objects.update_or_create(
            token=token,
            defaults={"user": request.user, "platform": platform},
        )
        from . import push
        try:
            push_enabled = push.is_configured()
        except Exception:
            push_enabled = False
        # push_enabled=False tells the app to check for new notifications
        # itself and show them in the phone's notification bar.
        return Response({
            "success": True, "message": "Device registered.",
            "data": {"push_enabled": push_enabled},
        }, status=status.HTTP_200_OK)


# POST /api/notifications/device/unregister/
# Body: { "token": "..." }
class UnregisterDeviceAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        token = read_text(request.data, "token", max_length=500)
        if not token:
            return Response({
                "success": False, "message": "token is required."
            }, status=status.HTTP_400_BAD_REQUEST)
        DeviceToken.objects.filter(token=token, user=request.user).delete()
        return Response({
            "success": True, "message": "Device removed."
        }, status=status.HTTP_200_OK)
