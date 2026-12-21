from django.db.models import Q
from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import CareCenter
from .serializers import CareCenterSerializer


def fail(message, code=status.HTTP_400_BAD_REQUEST, errors=None):
    body = {"success": False, "message": message}
    if errors:
        body["errors"] = errors
    return Response(body, status=code)


class MyCenterAPIView(APIView):
    """Caretaker admin: my center (null when not saved yet)."""
    permission_classes = [IsAuthenticated]

    def get(self, request):
        if request.user.role != "CARETAKER_ADMIN":
            return fail("Only Caretaker Admin has a center.", status.HTTP_403_FORBIDDEN)
        center = CareCenter.objects.filter(owner=request.user).first()
        return Response({
            "success": True,
            "data": CareCenterSerializer(center, context={"request": request}).data
            if center else None,
        })

    post = get


class SaveCenterAPIView(APIView):
    """Caretaker admin: create or update my center (multipart or JSON).
    has_center=false keeps only the UPI details."""
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "CARETAKER_ADMIN":
            return fail("Only Caretaker Admin can save a center.", status.HTTP_403_FORBIDDEN)
        center = CareCenter.objects.filter(owner=request.user).first()
        serializer = CareCenterSerializer(
            center, data=request.data, partial=center is not None,
            context={"request": request})
        if not serializer.is_valid():
            return fail("Validation failed.", errors=serializer.errors)
        center = serializer.save(owner=request.user)
        return Response({
            "success": True,
            "message": "Center details saved.",
            "data": CareCenterSerializer(center, context={"request": request}).data,
        }, status=status.HTTP_200_OK)


class CenterListAPIView(APIView):
    """Customers (and admins): active care centers.
    Filters: search, city, district_id, max_daily_rate."""
    permission_classes = [IsAuthenticated]

    def get(self, request):
        qs = CareCenter.objects.filter(
            has_center=True, is_active=True, owner__is_active=True
        ).select_related("owner", "district")
        params = request.query_params if request.method == "GET" else request.data
        if params.get("search"):
            s = params["search"].strip()
            qs = qs.filter(Q(name__icontains=s) | Q(city__icontains=s)
                           | Q(address__icontains=s))
        if params.get("city"):
            qs = qs.filter(city__iexact=params["city"].strip())
        if params.get("district_id"):
            qs = qs.filter(district_id=params["district_id"])
        if params.get("max_daily_rate"):
            qs = qs.filter(daily_rate__lte=params["max_daily_rate"])
        return Response({
            "success": True,
            "count": qs.count(),
            "data": CareCenterSerializer(qs, many=True, context={"request": request}).data,
        })

    post = get


class CenterDetailAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        params = request.query_params if request.method == "GET" else request.data
        center = CareCenter.objects.filter(
            id=params.get("center_id"), is_active=True).first()
        if not center:
            return fail("Center not found.", status.HTTP_404_NOT_FOUND)
        return Response({"success": True,
                         "data": CareCenterSerializer(center, context={"request": request}).data})

    post = get
