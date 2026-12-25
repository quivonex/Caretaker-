"""Caretaker admin: customer payments for the requests they handle.

One row per care request: customer, caretaker(s), total amount, paid,
pending (payment recorded but not verified) and due (not paid yet).
Plus instrument payments and, for a super admin, subscriptions."""
from decimal import Decimal

from django.db.models import Prefetch, Sum
from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.care_requests.models import CareRequest
from apps.caretakers.team import own_payments
from apps.common.pagination import paginate

from .models import Payment
from .serializers import PaymentSerializer
from .targets import care_request_amount

ADMIN_ROLES = ["SUPER_ADMIN", "CARETAKER_ADMIN"]
ZERO = Decimal("0.00")


def _money(v):
    return str((v or ZERO).quantize(Decimal("0.01")))


class PaymentsOverviewAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role not in ADMIN_ROLES:
            return Response({"success": False, "message": "Only Admin."},
                            status=status.HTTP_403_FORBIDDEN)

        from apps.assignments.models import Assignment
        requests_qs = CareRequest.objects.all().select_related(
            "customer", "service", "patient", "handled_by", "care_center",
        ).prefetch_related(
            Prefetch(
                "assignments",
                queryset=Assignment.objects.filter(
                    is_active=True,
                    status__in=["ACCEPTED", "COMPLETED"],
                ).select_related("caretaker"),
                to_attr="_overview_assignments",
            ),
        )
        payments = Payment.objects.filter(is_active=True).select_related(
            "customer", "care_request", "subscription__plan", "equipment_request")
        if request.user.role == "CARETAKER_ADMIN":
            requests_qs = requests_qs.filter(handled_by=request.user)
            payments = own_payments(request.user, payments)

        paid_total = payments.filter(status="SUCCESS").aggregate(s=Sum("amount"))["s"]
        pending_total = payments.filter(status="PENDING").aggregate(s=Sum("amount"))["s"]
        paid_count = payments.filter(status="SUCCESS").count()
        pending_count = payments.filter(status="PENDING").count()
        requests_qs, request_total = paginate(request, requests_qs)
        payments, payment_total = paginate(request, payments)

        rows = []
        due_total = ZERO
        for cr in requests_qs:
            if cr.status in ("PENDING", "REVIEWING"):
                continue
            total = care_request_amount(cr)
            mine = [p for p in payments if p.care_request_id == cr.id]
            waiting = [p for p in mine if p.status in ("SUCCESS", "PENDING")]
            if cr.status in ("CANCELLED", "REJECTED") and not waiting:
                continue
            paid = sum((p.amount for p in mine if p.status == "SUCCESS"), ZERO)
            pending = sum((p.amount for p in mine if p.status == "PENDING"), ZERO)
            due = (ZERO if cr.status in ("CANCELLED", "REJECTED")
                   else max(total - paid - pending, ZERO))
            due_total += due
            caretakers = [
                a.caretaker.get_full_name() or a.caretaker.email
                for a in cr._overview_assignments
            ]
            rows.append({
                "care_request_id": cr.id,
                "customer_name": cr.customer.get_full_name() or cr.customer.email,
                "customer_email": cr.customer.email,
                "patient_name": cr.patient.patient_name,
                "service_name": cr.service.name,
                "caretakers": caretakers,
                "request_status": cr.status,
                "total_amount": _money(total),
                "paid_amount": _money(paid),
                "pending_amount": _money(pending),
                "due_amount": _money(due),
                "payment_status": "PAID" if paid >= total and total > 0
                else ("PARTIAL" if paid > 0 else "UNPAID"),
            })

        return Response({
            "success": True,
            "summary": {
                "paid_amount": _money(paid_total),
                "pending_amount": _money(pending_total),
                "due_amount": _money(due_total),
                "paid_count": paid_count,
                "pending_count": pending_count,
            },
            "request_count": request_total,
            "payment_count": payment_total,
            "requests": rows,
            "payments": PaymentSerializer(payments, many=True).data,
        })
