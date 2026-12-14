"""Caretaker payouts: caretaker sees pending / paid; admin pays."""
from decimal import Decimal, InvalidOperation

from django.conf import settings
from django.db.models import Sum
from django.db.models.signals import post_save
from django.dispatch import receiver
from django.shortcuts import get_object_or_404
from django.utils import timezone
from rest_framework import serializers, status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.assignments.models import Assignment

from .models import CaretakerPayout

ADMIN_ROLES = ["SUPER_ADMIN", "CARETAKER_ADMIN"]


def share_percent():
    return Decimal(str(getattr(settings, "CARETAKER_SHARE_PERCENT", 70)))


class CaretakerPayoutSerializer(serializers.ModelSerializer):
    caretaker_email = serializers.EmailField(source="caretaker.email", read_only=True)
    caretaker_name = serializers.SerializerMethodField()
    care_request_id = serializers.IntegerField(
        source="assignment.care_request_id", read_only=True, default=None)
    patient_name = serializers.CharField(
        source="assignment.care_request.patient.patient_name",
        read_only=True, default=None)

    class Meta:
        model = CaretakerPayout
        fields = [
            "id", "caretaker", "caretaker_email", "caretaker_name",
            "assignment", "care_request_id", "patient_name",
            "amount", "description", "status", "payment_reference",
            "paid_at", "created_at", "updated_at",
        ]

    def get_caretaker_name(self, obj):
        return obj.caretaker.get_full_name() or obj.caretaker.email


def summary(queryset):
    def total(st):
        value = queryset.filter(status=st).aggregate(s=Sum("amount"))["s"] or Decimal("0")
        return str(Decimal(value).quantize(Decimal("0.01")))
    return {
        "pending_amount": total("PENDING"),
        "paid_amount": total("PAID"),
        "pending_count": queryset.filter(status="PENDING").count(),
        "paid_count": queryset.filter(status="PAID").count(),
    }


@receiver(post_save, sender=Assignment, dispatch_uid="payout_on_assignment_complete")
def create_payout_on_completion(sender, instance, **kwargs):
    if instance.status != "COMPLETED":
        return
    if CaretakerPayout.objects.filter(assignment=instance).exists():
        return
    from apps.payments.targets import care_request_amount
    try:
        base = care_request_amount(instance.care_request)
    except Exception:
        base = Decimal("0")
    amount = (base * share_percent() / Decimal("100")).quantize(Decimal("0.01"))
    CaretakerPayout.objects.create(
        caretaker=instance.caretaker,
        assignment=instance,
        amount=amount,
        description=f"Care request #{instance.care_request_id}",
    )


def _fail(message, code=status.HTTP_400_BAD_REQUEST):
    return Response({"success": False, "message": message}, status=code)


class MyPayoutsAPIView(APIView):
    """Caretaker: list + totals (pending / paid)."""
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "CARETAKER":
            return _fail("Only Caretaker can view own payouts.", status.HTTP_403_FORBIDDEN)
        qs = CaretakerPayout.objects.filter(caretaker=request.user).exclude(status="CANCELLED")
        return Response({
            "success": True,
            "summary": summary(qs),
            "data": CaretakerPayoutSerializer(qs.select_related("assignment__care_request__patient"), many=True).data,
        })


class AllPayoutsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role not in ADMIN_ROLES:
            return _fail("Only Admin can view payouts.", status.HTTP_403_FORBIDDEN)
        qs = CaretakerPayout.objects.select_related("caretaker")
        if request.user.role == "CARETAKER_ADMIN":
            from .team import team_user_ids
            qs = qs.filter(caretaker_id__in=team_user_ids(request.user))
        if request.data.get("status"):
            qs = qs.filter(status=str(request.data["status"]).upper())
        if request.data.get("caretaker_id"):
            qs = qs.filter(caretaker_id=request.data["caretaker_id"])
        return Response({
            "success": True,
            "summary": summary(qs),
            "data": CaretakerPayoutSerializer(qs, many=True).data,
        })


class CreatePayoutAPIView(APIView):
    """Admin: add a payout by hand (bonus, extra visit ...)."""
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role not in ADMIN_ROLES:
            return _fail("Only Admin can add payouts.", status.HTTP_403_FORBIDDEN)
        from apps.accounts.models import User
        caretaker = get_object_or_404(User, id=request.data.get("caretaker_id"), role="CARETAKER")
        from .team import in_team
        if not in_team(request.user, caretaker.id):
            return _fail("This caretaker is not in your team.", status.HTTP_403_FORBIDDEN)
        try:
            amount = Decimal(str(request.data.get("amount")))
        except (InvalidOperation, TypeError):
            return _fail("Valid amount is required.")
        if amount <= 0:
            return _fail("Amount must be greater than zero.")
        payout = CaretakerPayout.objects.create(
            caretaker=caretaker, amount=amount,
            description=request.data.get("description", "") or "Payout",
        )
        return Response({"success": True, "message": "Payout added.",
                         "data": CaretakerPayoutSerializer(payout).data},
                        status=status.HTTP_201_CREATED)


class UpdatePayoutAPIView(APIView):
    """Admin: change amount, mark PAID (with reference) or CANCELLED."""
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role not in ADMIN_ROLES:
            return _fail("Only Admin can update payouts.", status.HTTP_403_FORBIDDEN)
        payout = get_object_or_404(CaretakerPayout, id=request.data.get("payout_id"))
        from .team import in_team
        if not in_team(request.user, payout.caretaker_id):
            return _fail("This caretaker is not in your team.", status.HTTP_403_FORBIDDEN)
        if payout.status == "PAID":
            return _fail("This payout is already paid.")
        if request.data.get("amount") not in (None, ""):
            try:
                payout.amount = Decimal(str(request.data["amount"]))
            except InvalidOperation:
                return _fail("Invalid amount.")
        new_status = str(request.data.get("status") or payout.status).upper()
        if new_status not in ["PENDING", "PAID", "CANCELLED"]:
            return _fail("Invalid status.")
        if new_status == "PAID":
            ref = (request.data.get("payment_reference") or "").strip()
            if not ref:
                return _fail("payment_reference (UTR / transaction id) is required.")
            payout.payment_reference = ref
            payout.paid_at = timezone.now()
            payout.paid_by = request.user
        payout.status = new_status
        payout.save()
        if new_status == "PAID":
            from apps.notifications.signals import notify
            notify([payout.caretaker_id], "Payment received",
                   f"Rs. {payout.amount} has been paid to you. Ref: {payout.payment_reference}",
                   "PAYMENT", payout.id)
        return Response({"success": True, "message": "Payout updated.",
                         "data": CaretakerPayoutSerializer(payout).data})
