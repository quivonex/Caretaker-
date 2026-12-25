from apps.common.params import read_id
# ==========================================================
# Customer details for administrators
#
#   POST /api/customers/admin/list/    {search?, is_active?}
#   POST /api/customers/admin/detail/  {customer_id}
#
# Used by: Super Admin panel, Caretaker Admin (panel + mobile app).
# The list returns every registered customer (also those without any
# care request yet) with contact details and activity counts. The
# detail returns the profile, addresses, patients, care requests,
# instrument requests, payments, complaints and subscriptions.
# ==========================================================
from django.db.models import Count, Q, Sum
from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.accounts.models import User

from .models import CustomerAddress
from .serializers import CustomerAddressSerializer

ADMIN_ROLES = ["SUPER_ADMIN", "CARETAKER_ADMIN"]


def _bool(value):
    if isinstance(value, bool):
        return value
    if value in (None, ""):
        return None
    return str(value).strip().lower() in ("1", "true", "yes", "active")


def _full_name(user):
    return (user.get_full_name() or "").strip()


def _default_address(user):
    address = (
        CustomerAddress.objects.filter(customer=user)
        .order_by("-is_default", "-created_at")
        .first()
    )
    if not address:
        return None
    return {
        "id": address.id,
        "text": ", ".join(
            x for x in [address.address_line_1, address.address_line_2,
                        address.landmark, address.city, address.state,
                        address.pincode] if x
        ),
        "city": address.city,
        "state": address.state,
        "pincode": address.pincode,
    }


def _summary(user):
    return {
        "id": user.id,
        "user_id": user.id,
        "email": user.email,
        "first_name": user.first_name,
        "last_name": user.last_name,
        "full_name": _full_name(user),
        "phone": user.phone or "",
        "is_active": user.is_active,
        "is_verified": user.is_verified,
        "date_joined": user.date_joined,
        "last_login": user.last_login,
        "default_address": _default_address(user),
        "patients_count": getattr(user, "n_patients", 0),
        "addresses_count": getattr(user, "n_addresses", 0),
        "care_requests_count": getattr(user, "n_requests", 0),
        "equipment_requests_count": getattr(user, "n_equipment", 0),
        "complaints_count": getattr(user, "n_complaints", 0),
        "subscriptions_count": getattr(user, "n_subscriptions", 0),
        "payments_count": getattr(user, "n_payments", 0),
        "total_paid": str(getattr(user, "total_paid", None) or "0.00"),
    }


def _customers():
    return User.objects.filter(role="CUSTOMER").annotate(
        n_patients=Count("patients", distinct=True),
        n_addresses=Count("customer_addresses", distinct=True),
        n_requests=Count("care_requests", distinct=True),
        n_equipment=Count("equipment_requests", distinct=True),
        n_complaints=Count("customer_complaints", distinct=True),
        n_subscriptions=Count("subscriptions", distinct=True),
        n_payments=Count("payments", distinct=True),
    )


def _own_customers(user, queryset):
    if user.role != "CARETAKER_ADMIN":
        return queryset
    return queryset.filter(
        Q(care_requests__handled_by=user)
        | Q(equipment_requests__item__owner=user)
    ).distinct()


class _AdminOnly(APIView):
    permission_classes = [IsAuthenticated]

    def denied(self):
        return Response(
            {"success": False, "message": "Only administrators can view customers."},
            status=status.HTTP_403_FORBIDDEN,
        )


class AdminCustomerListAPIView(_AdminOnly):
    def post(self, request):
        if request.user.role not in ADMIN_ROLES:
            return self.denied()
        data = request.data if hasattr(request.data, "get") else {}
        qs = _own_customers(request.user, _customers())
        search = str(data.get("search") or request.query_params.get("search") or "").strip()
        if search:
            qs = qs.filter(
                Q(email__icontains=search) | Q(first_name__icontains=search)
                | Q(last_name__icontains=search) | Q(phone__icontains=search)
            )
        active = _bool(data.get("is_active"))
        if active is not None:
            qs = qs.filter(is_active=active)
        qs = qs.order_by("-date_joined")

        # Successful payments total per customer (one extra query).
        from apps.payments.models import Payment
        totals = dict(
            Payment.objects.filter(customer__in=qs, status="SUCCESS")
            .values_list("customer_id")
            .annotate(total=Sum("amount"))
            .values_list("customer_id", "total")
        )
        rows = []
        for user in qs:
            user.total_paid = totals.get(user.id)
            rows.append(_summary(user))
        return Response({"success": True, "count": len(rows), "data": rows})

    get = post


class AdminCustomerDetailAPIView(_AdminOnly):
    def post(self, request):
        if request.user.role not in ADMIN_ROLES:
            return self.denied()
        data = request.data if hasattr(request.data, "get") else {}
        customer_id = (
            data.get("customer_id") or data.get("id")
            or read_id(request.query_params, "customer_id", required=False)
        )
        user = (
            _own_customers(request.user, _customers()).filter(id=customer_id).first()
            if customer_id else None
        )
        if not user:
            return Response(
                {"success": False, "message": "Customer not found."},
                status=status.HTTP_404_NOT_FOUND,
            )

        from apps.care_requests.models import CareRequest
        from apps.care_requests.serializers import CareRequestSerializer
        from apps.complaints.models import Complaint
        from apps.complaints.serializers import ComplaintSerializer
        from apps.equipment.models import EquipmentRequest
        from apps.equipment.serializers import EquipmentRequestSerializer
        from apps.patients.models import Patient
        from apps.patients.serializers import PatientSerializer
        from apps.payments.models import Payment
        from apps.payments.serializers import PaymentSerializer
        from apps.subscriptions.models import CustomerSubscription
        from apps.subscriptions.serializers import CustomerSubscriptionSerializer

        ctx = {"request": request}
        payments = Payment.objects.filter(customer=user).order_by("-id")
        user.total_paid = payments.filter(status="SUCCESS").aggregate(
            t=Sum("amount"))["t"]

        result = _summary(user)
        result.update({
            "addresses": CustomerAddressSerializer(
                CustomerAddress.objects.filter(customer=user), many=True).data,
            "patients": PatientSerializer(
                Patient.objects.filter(customer=user).select_related("address"),
                many=True, context=ctx).data,
            "care_requests": CareRequestSerializer(
                CareRequest.objects.filter(customer=user).order_by("-created_at"),
                many=True, context=ctx).data,
            "equipment_requests": EquipmentRequestSerializer(
                EquipmentRequest.objects.filter(customer=user).order_by("-id"),
                many=True, context=ctx).data,
            "payments": PaymentSerializer(payments, many=True, context=ctx).data,
            "complaints": ComplaintSerializer(
                Complaint.objects.filter(customer=user).order_by("-created_at"),
                many=True, context=ctx).data,
            "subscriptions": CustomerSubscriptionSerializer(
                CustomerSubscription.objects.filter(customer=user).order_by("-id"),
                many=True, context=ctx).data,
        })
        return Response({"success": True, "data": result})

    get = post
