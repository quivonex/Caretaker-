from decimal import Decimal, InvalidOperation

from django.shortcuts import get_object_or_404
from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.notifications.signals import admin_ids, notify
from .models import EquipmentRequest
from .serializers import EquipmentRequestSerializer


def is_admin(user):
    return user.role in ["SUPER_ADMIN", "CARETAKER_ADMIN"]


def ok(message, data=None, code=status.HTTP_200_OK):
    body = {"success": True, "message": message}
    if data is not None:
        body["data"] = data
    return Response(body, status=code)


def fail(message, code=status.HTTP_400_BAD_REQUEST, errors=None):
    body = {"success": False, "message": message}
    if errors:
        body["errors"] = errors
    return Response(body, status=code)


# 1. Create - Customer
class CreateEquipmentRequestAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "CUSTOMER":
            return fail("Only Customer can request equipment.", status.HTTP_403_FORBIDDEN)
        serializer = EquipmentRequestSerializer(
            data=request.data, context={"request": request}
        )
        if not serializer.is_valid():
            return fail("Validation failed.", errors=serializer.errors)
        item = serializer.save(customer=request.user)
        notify(admin_ids(), "New instrument request",
               f"{item.equipment_name} x{item.quantity} requested by "
               f"{request.user.email}.", "GENERAL", item.id)
        return ok("Instrument request submitted.",
                  EquipmentRequestSerializer(item).data, status.HTTP_201_CREATED)


# 2. My list - Customer
class MyEquipmentRequestsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        items = EquipmentRequest.objects.filter(customer=request.user)
        return ok("Instrument requests fetched.",
                  EquipmentRequestSerializer(items, many=True).data)


# 3. All - Admin (optional ?status=)
class AllEquipmentRequestsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        if not is_admin(request.user):
            return fail("Only Admin can view all instrument requests.", status.HTTP_403_FORBIDDEN)
        items = EquipmentRequest.objects.select_related("customer", "patient", "address")
        wanted = request.query_params.get("status")
        if wanted:
            items = items.filter(status=wanted.upper())
        return ok("Instrument requests fetched.",
                  EquipmentRequestSerializer(items, many=True).data)


# 4. Detail - owner or admin
class EquipmentRequestDetailAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        item = get_object_or_404(EquipmentRequest, id=request.data.get("equipment_request_id"))
        if not is_admin(request.user) and item.customer_id != request.user.id:
            return fail("Not allowed.", status.HTTP_403_FORBIDDEN)
        return ok("Instrument request fetched.", EquipmentRequestSerializer(item).data)


# 5. Cancel - Customer (only while pending)
class CancelEquipmentRequestAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        item = get_object_or_404(
            EquipmentRequest,
            id=request.data.get("equipment_request_id"),
            customer=request.user,
        )
        if item.status != "PENDING":
            return fail("Only pending requests can be cancelled.")
        item.status = "CANCELLED"
        item.save(update_fields=["status", "updated_at"])
        return ok("Instrument request cancelled.", EquipmentRequestSerializer(item).data)


# 6. Update status - Admin
class UpdateEquipmentRequestStatusAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        # Caretaker admins only see instrument requests; the super admin
        # approves and delivers them.
        if request.user.role != "SUPER_ADMIN":
            return fail("Only Super Admin can update instrument requests.", status.HTTP_403_FORBIDDEN)
        item = get_object_or_404(EquipmentRequest, id=request.data.get("equipment_request_id"))

        new_status = (request.data.get("status") or "").upper()
        valid = [c[0] for c in EquipmentRequest.STATUS_CHOICES]
        if new_status not in valid:
            return fail("Invalid status.", errors={"valid_statuses": valid})

        amount = request.data.get("quoted_amount")
        if amount not in (None, ""):
            try:
                item.quoted_amount = Decimal(str(amount))
            except InvalidOperation:
                return fail("Invalid quoted_amount.")
            if item.quoted_amount < 0:
                return fail("quoted_amount cannot be negative.")

        if "admin_notes" in request.data:
            item.admin_notes = request.data.get("admin_notes")
        item.status = new_status
        item.handled_by = request.user
        item.save()

        notify([item.customer_id], "Instrument request updated",
               f"Your request for {item.equipment_name} is now "
               f"{item.get_status_display()}.", "GENERAL", item.id)
        return ok("Instrument request updated.", EquipmentRequestSerializer(item).data)
