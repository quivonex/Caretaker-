from decimal import Decimal, InvalidOperation

from django.db import transaction
from django.shortcuts import get_object_or_404
from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.notifications.signals import admin_ids, notify
from .models import EquipmentItem, EquipmentRequest
from .serializers import EquipmentItemSerializer, EquipmentRequestSerializer


from apps.common.params import read_id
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
        # Catalog requests go to the instrument's owner.
        notify([item.item.owner_id] if item.item_id else admin_ids(), "New instrument request",
               f"{item.equipment_name} x{item.quantity} requested by "
               f"{request.user.email}.", "GENERAL", item.id)
        return ok("Instrument request submitted.",
                  EquipmentRequestSerializer(item, context={"request": request}).data, status.HTTP_201_CREATED)


# 2. My list - Customer
class MyEquipmentRequestsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        items = EquipmentRequest.objects.filter(customer=request.user)
        return ok("Instrument requests fetched.",
                  EquipmentRequestSerializer(items, many=True, context={"request": request}).data)


# 3. All - Admin (optional ?status=)
class AllEquipmentRequestsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        if not is_admin(request.user):
            return fail("Only Admin can view all instrument requests.", status.HTTP_403_FORBIDDEN)
        items = EquipmentRequest.objects.select_related(
            "customer", "patient", "address", "item")
        if request.user.role == "CARETAKER_ADMIN":
            # Requests for my instruments, plus old requests without an item.
            from django.db.models import Q
            items = items.filter(Q(item__owner=request.user) | Q(item__isnull=True))
        wanted = request.query_params.get("status")
        if wanted:
            items = items.filter(status=wanted.upper())
        return ok("Instrument requests fetched.",
                  EquipmentRequestSerializer(items, many=True, context={"request": request}).data)


# 4. Detail - owner or admin
class EquipmentRequestDetailAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        qs = EquipmentRequest.objects.all()
        if request.user.role == "CARETAKER_ADMIN":
            from django.db.models import Q
            qs = qs.filter(Q(item__owner=request.user) | Q(item__isnull=True))
        elif request.user.role != "SUPER_ADMIN":
            qs = qs.filter(customer=request.user)
        item = get_object_or_404(qs, id=read_id(request.data, "equipment_request_id"))
        return ok("Instrument request fetched.", EquipmentRequestSerializer(item, context={"request": request}).data)


# 5. Cancel - Customer (only while pending)
class CancelEquipmentRequestAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        item = get_object_or_404(
            EquipmentRequest,
            id=read_id(request.data, "equipment_request_id"),
            customer=request.user,
        )
        if item.status != "PENDING":
            return fail("Only pending requests can be cancelled.")
        item.status = "CANCELLED"
        item.save(update_fields=["status", "updated_at"])
        return ok("Instrument request cancelled.", EquipmentRequestSerializer(item, context={"request": request}).data)


# 6. Update status - Admin
class UpdateEquipmentRequestStatusAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        # The super admin handles every request; a caretaker admin handles
        # requests for the instruments they listed.
        with transaction.atomic():
            item = get_object_or_404(
                EquipmentRequest.objects.select_for_update().select_related("item"),
                id=read_id(request.data, "equipment_request_id"))
            is_owner = (request.user.role == "CARETAKER_ADMIN" and item.item_id
                        and item.item.owner_id == request.user.id)
            if request.user.role != "SUPER_ADMIN" and not is_owner:
                return fail("Only the instrument's owner or Super Admin can update this request.",
                            status.HTTP_403_FORBIDDEN)

            new_status = (request.data.get("status") or "").upper()
            valid = [c[0] for c in EquipmentRequest.STATUS_CHOICES]
            if new_status not in valid:
                return fail("Invalid status.", errors={"valid_statuses": valid})
            allowed = {
                "PENDING": {"APPROVED", "REJECTED"},
                "APPROVED": {"DELIVERED", "CANCELLED"},
                "DELIVERED": {"RETURNED"},
            }
            if (item.status == "DELIVERED" and new_status == "RETURNED"
                    and item.request_type != "RENT"):
                return fail("Only rented instruments can be returned.")
            if new_status not in allowed.get(item.status, set()):
                return fail("This status change is not allowed.")

            amount = request.data.get("quoted_amount")
            if amount not in (None, ""):
                try:
                    item.quoted_amount = Decimal(str(amount))
                except InvalidOperation:
                    return fail("Invalid quoted_amount.")
                if item.quoted_amount < 0:
                    return fail("quoted_amount cannot be negative.")

            equipment_item = None
            if item.item_id:
                equipment_item = EquipmentItem.objects.select_for_update().get(
                    pk=item.item_id)
            if new_status == "APPROVED" and equipment_item is not None:
                if equipment_item.stock < item.quantity:
                    return fail("Not enough stock for this request.")
                equipment_item.stock -= item.quantity
                equipment_item.save(update_fields=["stock", "updated_at"])
            elif (item.status == "APPROVED" and new_status == "CANCELLED"
                  and equipment_item is not None):
                equipment_item.stock += item.quantity
                equipment_item.save(update_fields=["stock", "updated_at"])
            elif (item.status == "DELIVERED" and new_status == "RETURNED"
                  and item.request_type == "RENT" and equipment_item is not None):
                equipment_item.stock += item.quantity
                equipment_item.save(update_fields=["stock", "updated_at"])

            if "admin_notes" in request.data:
                item.admin_notes = request.data.get("admin_notes")
            item.status = new_status
            item.handled_by = request.user
            item.save()

        notify([item.customer_id], "Instrument request updated",
               f"Your request for {item.equipment_name} is now "
               f"{item.get_status_display()}.", "GENERAL", item.id)
        return ok("Instrument request updated.", EquipmentRequestSerializer(item, context={"request": request}).data)


# ---------- Instruments catalog ----------
def _item_params(request):
    return request.query_params if request.method == "GET" else request.data


class EquipmentItemListAPIView(APIView):
    """Everyone: active instruments with prices. Filters: mode SELL|RENT
    (BOTH items appear in both), search, owner_id, mine=true (admin's own,
    including inactive)."""
    permission_classes = [IsAuthenticated]

    def get(self, request):
        p = _item_params(request)
        items = EquipmentItem.objects.select_related("owner")
        if str(p.get("mine", "")).lower() in ("1", "true", "yes") and is_admin(request.user):
            items = items.filter(owner=request.user)
        else:
            items = items.filter(is_active=True, owner__is_active=True)
        mode = str(p.get("mode") or "").upper()
        if mode in ("SELL", "RENT"):
            items = items.filter(mode__in=[mode, "BOTH"])
        if p.get("search"):
            items = items.filter(name__icontains=str(p["search"]).strip())
        if p.get("owner_id"):
            items = items.filter(owner_id=p["owner_id"])
        return ok("Instruments fetched.",
                  EquipmentItemSerializer(items, many=True, context={"request": request}).data)

    post = get


class CreateEquipmentItemAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if not is_admin(request.user):
            return fail("Only Admin can add instruments.", status.HTTP_403_FORBIDDEN)
        serializer = EquipmentItemSerializer(data=request.data, context={"request": request})
        if not serializer.is_valid():
            return fail("Validation failed.", errors=serializer.errors)
        item = serializer.save(owner=request.user)
        return ok("Instrument added.", EquipmentItemSerializer(
            item, context={"request": request}).data, status.HTTP_201_CREATED)


def _own_item(request):
    item = get_object_or_404(EquipmentItem, id=read_id(request.data, "item_id"))
    if request.user.role != "SUPER_ADMIN" and item.owner_id != request.user.id:
        return None
    return item


class UpdateEquipmentItemAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if not is_admin(request.user):
            return fail("Only Admin can change instruments.", status.HTTP_403_FORBIDDEN)
        item = _own_item(request)
        if item is None:
            return fail("This is not your instrument.", status.HTTP_403_FORBIDDEN)
        serializer = EquipmentItemSerializer(
            item, data=request.data, partial=True, context={"request": request})
        if not serializer.is_valid():
            return fail("Validation failed.", errors=serializer.errors)
        serializer.save()
        return ok("Instrument updated.", serializer.data)


class DeleteEquipmentItemAPIView(APIView):
    """Hides the instrument (old requests keep pointing to it)."""
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if not is_admin(request.user):
            return fail("Only Admin can remove instruments.", status.HTTP_403_FORBIDDEN)
        item = _own_item(request)
        if item is None:
            return fail("This is not your instrument.", status.HTTP_403_FORBIDDEN)
        item.is_active = False
        item.save(update_fields=["is_active", "updated_at"])
        return ok("Instrument removed.")
