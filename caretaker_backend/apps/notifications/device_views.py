# ==========================================================
# Device token APIs (Firebase Cloud Messaging)
# Called by the mobile app and the admin panel after login
# (register) and before logout (unregister).
# ==========================================================
from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import DeviceToken


# POST /api/notifications/device/register/
# Body: { "token": "...", "platform": "ANDROID" | "IOS" | "WEB" }
class RegisterDeviceAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        token = (request.data.get("token") or "").strip()
        platform = (request.data.get("platform") or "ANDROID").upper()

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
        return Response({
            "success": True, "message": "Device registered."
        }, status=status.HTTP_200_OK)


# POST /api/notifications/device/unregister/
# Body: { "token": "..." }
class UnregisterDeviceAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        token = (request.data.get("token") or "").strip()
        if token:
            DeviceToken.objects.filter(
                token=token, user=request.user
            ).delete()
        return Response({
            "success": True, "message": "Device removed."
        }, status=status.HTTP_200_OK)
