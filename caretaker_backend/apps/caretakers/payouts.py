from apps.common.params import read_decimal, read_id, read_ids, read_text
from apps.common.pagination import paginate
"""Caretaker payouts: caretaker sees pending / paid; admin pays."""
from datetime import timedelta
from decimal import Decimal, InvalidOperation

from django.conf import settings
from django.db import transaction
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
    caretaker_upi_id = serializers.SerializerMethodField()
    caretaker_bank = serializers.SerializerMethodField()
    upi_link = serializers.SerializerMethodField()
    caretaker_upi_qr = serializers.SerializerMethodField()
    status_label = serializers.CharField(source="get_status_display", read_only=True)

    class Meta:
        model = CaretakerPayout
        fields = [
            "id", "caretaker", "caretaker_email", "caretaker_name",
            "assignment", "care_request_id", "patient_name",
            "amount", "description", "status", "payment_reference",
            "payment_method", "requested_at", "razorpay_payout_id",
            "gateway_status", "caretaker_upi_id", "caretaker_bank",
            "upi_link", "caretaker_upi_qr", "status_label",
            "paid_at", "created_at", "updated_at",
        ]

    def _profile(self, obj):
        return getattr(obj.caretaker, "caretaker_profile", None)

    def get_caretaker_upi_id(self, obj):
        p = self._profile(obj)
        return (p.upi_id or None) if p else None

    def get_caretaker_bank(self, obj):
        p = self._profile(obj)
        if not p or not p.bank_account_number:
            return None
        return {
            "holder": p.bank_account_holder,
            "bank_name": p.bank_name,
            "account_number": p.bank_account_number,
            "ifsc": p.bank_ifsc,
        }

    def get_caretaker_upi_qr(self, obj):
        p = self._profile(obj)
        if not p or not p.upi_qr:
            return None
        request = self.context.get("request")
        url = p.upi_qr.url
        return request.build_absolute_uri(url) if request else url

    def get_upi_link(self, obj):
        """upi://pay link; shown as a QR code that any UPI app can scan."""
        upi = self.get_caretaker_upi_id(obj)
        if not upi or obj.status != "PENDING":
            return None
        return upi_pay_link(upi, self.get_caretaker_name(obj), obj.amount,
                            f"Caretaker payout {obj.id}")

    def get_caretaker_name(self, obj):
        return obj.caretaker.get_full_name() or obj.caretaker.email


def upi_pay_link(vpa, name, amount, note):
    from urllib.parse import quote
    amount = Decimal(amount).quantize(Decimal("0.01"))
    return (f"upi://pay?pa={quote(vpa)}&pn={quote(name)}"
            f"&am={amount}&cu=INR&tn={quote(note)}")


def summary(queryset):
    def total(st):
        value = queryset.filter(status=st).aggregate(s=Sum("amount"))["s"] or Decimal("0")
        return str(Decimal(value).quantize(Decimal("0.01")))
    return {
        "pending_amount": total("PENDING"),
        "paid_amount": total("PAID"),
        "pending_count": queryset.filter(status="PENDING").count(),
        "paid_count": queryset.filter(status="PAID").count(),
        "requested_amount": str(Decimal(
            queryset.filter(status="PENDING", requested_at__isnull=False)
            .aggregate(s=Sum("amount"))["s"] or 0).quantize(Decimal("0.01"))),
        "requested_count": queryset.filter(
            status="PENDING", requested_at__isnull=False).count(),
    }


def _job_label(cr):
    try:
        return f"{cr.service.name} - {cr.patient.patient_name}"
    except Exception:
        return "Care job"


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
        description=_job_label(instance.care_request),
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
            "data": CaretakerPayoutSerializer(qs.select_related("assignment__care_request__patient"), many=True, context={"request": request}).data,
        })


class AllPayoutsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role not in ADMIN_ROLES:
            return _fail("Only Admin can view payouts.", status.HTTP_403_FORBIDDEN)
        qs = CaretakerPayout.objects.select_related(
            "caretaker", "caretaker__caretaker_profile",
            "assignment", "assignment__care_request",
            "assignment__care_request__patient",
        )
        if request.user.role == "CARETAKER_ADMIN":
            from .team import team_user_ids
            qs = qs.filter(caretaker_id__in=team_user_ids(request.user))
        if request.data.get("status"):
            qs = qs.filter(status=str(request.data["status"]).upper())
        if read_id(request.data, "caretaker_id", required=False):
            qs = qs.filter(caretaker_id=request.data["caretaker_id"])
        totals = summary(qs)
        qs, total = paginate(request, qs)
        return Response({
            "success": True,
            "count": total,
            "summary": totals,
            "data": CaretakerPayoutSerializer(qs, many=True, context={"request": request}).data,
        })


class CreatePayoutAPIView(APIView):
    """Admin: add a payout by hand (bonus, extra visit ...)."""
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role not in ADMIN_ROLES:
            return _fail("Only Admin can add payouts.", status.HTTP_403_FORBIDDEN)
        from apps.accounts.models import User
        caretaker = get_object_or_404(User, id=read_id(request.data, "caretaker_id"), role="CARETAKER")
        from .team import in_team
        if not in_team(request.user, caretaker.id):
            return _fail("This caretaker is not in your team.", status.HTTP_403_FORBIDDEN)
        amount = read_decimal(request.data, "amount")
        if amount <= 0:
            return _fail("Amount must be greater than zero.")
        payout = CaretakerPayout.objects.create(
            caretaker=caretaker, amount=amount,
            description=read_text(request.data, "description", required=False,
                                  max_length=255) or "Payout",
        )
        return Response({"success": True, "message": "Payout added.",
                         "data": CaretakerPayoutSerializer(payout, context={"request": request}).data},
                        status=status.HTTP_201_CREATED)


class UpdatePayoutAPIView(APIView):
    """Admin: change amount, mark PAID (with reference) or CANCELLED."""
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role not in ADMIN_ROLES:
            return _fail("Only Admin can update payouts.", status.HTTP_403_FORBIDDEN)
        with transaction.atomic():
            payout = get_object_or_404(
                CaretakerPayout.objects.select_for_update(),
                id=read_id(request.data, "payout_id"))
            from .team import in_team
            if not in_team(request.user, payout.caretaker_id):
                return _fail("This caretaker is not in your team.", status.HTTP_403_FORBIDDEN)
            if payout.status == "PAID":
                return _fail("This payout is already paid.")
            if request.data.get("amount") not in (None, ""):
                payout.amount = read_decimal(request.data, "amount")
                if payout.amount <= 0:
                    return _fail("Amount must be greater than zero.")
            new_status = str(request.data.get("status") or payout.status).upper()
            if new_status not in ["PENDING", "PAID", "CANCELLED"]:
                return _fail("Invalid status.")
            if new_status == "PAID" and payout.status != "PENDING":
                return _fail("PAID is allowed only from PENDING.")
            if new_status == "PAID":
                ref = read_text(request.data, "payment_reference",
                                required=False, max_length=150)
                if not ref:
                    return _fail("payment_reference (UTR / transaction id) is required.")
                payout.payment_reference = ref
                payout.payment_method = str(
                    request.data.get("payment_method") or "UPI").upper()[:20]
                payout.paid_at = timezone.now()
                payout.paid_by = request.user
            payout.status = new_status
            payout.save()
            from apps.audit_logs.helpers import log_action
            log_action(request, "UPDATE", "PAYMENTS", payout,
                       "Payout updated.")
        if new_status == "PAID":
            notify_paid(payout)
        return Response({"success": True, "message": "Payout updated.",
                         "data": CaretakerPayoutSerializer(payout, context={"request": request}).data})


def notify_paid(payout):
    from apps.notifications.signals import notify
    notify([payout.caretaker_id], "Payment received",
           f"Rs. {payout.amount} has been paid to you. Ref: {payout.payment_reference}",
           "PAYMENT", payout.id)


def _team_admin_ids(caretaker):
    """Who should hear about a caretaker's payment request."""
    from apps.accounts.models import User
    profile = getattr(caretaker, "caretaker_profile", None)
    if profile and profile.created_by_id:
        return [profile.created_by_id]
    return list(User.objects.filter(
        role__in=ADMIN_ROLES, is_active=True).values_list("id", flat=True))


class RequestPayoutAPIView(APIView):
    """Caretaker: ask the admin to pay pending payments.
    Body: payout_ids (optional list). Empty = every pending payment."""
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "CARETAKER":
            return _fail("Only Caretaker can request payment.", status.HTTP_403_FORBIDDEN)
        qs = CaretakerPayout.objects.filter(caretaker=request.user, status="PENDING")
        ids = read_ids(request.data, "payout_ids", required=False)
        if ids:
            qs = qs.filter(id__in=ids)
        rows = list(qs)
        if not rows:
            return _fail("There is no pending payment to request.")
        now = timezone.now()
        cutoff = now - timedelta(hours=24)
        if all(p.requested_at and p.requested_at >= cutoff for p in rows):
            return _fail("You have already requested this payment.")
        total = Decimal("0")
        for p in rows:
            p.requested_at = now
            total += p.amount
        CaretakerPayout.objects.bulk_update(rows, ["requested_at"])
        name = request.user.get_full_name() or request.user.email
        from apps.notifications.signals import notify
        notify(_team_admin_ids(request.user), "Payment request",
               f"{name} requested Rs. {total} for {len(rows)} job(s).",
               "PAYMENT", rows[0].id)
        return Response({"success": True,
                         "message": f"Payment request of Rs. {total} sent to your admin.",
                         "data": {"amount": str(total), "count": len(rows)}})


class PayoutsByCaretakerAPIView(APIView):
    """Admin: per caretaker - paid, still to pay, requested."""
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role not in ADMIN_ROLES:
            return _fail("Only Admin can view payouts.", status.HTTP_403_FORBIDDEN)
        from .team import team_profiles
        profiles = team_profiles(request.user).filter(is_active=True)
        rows = []
        for p in profiles:
            qs = CaretakerPayout.objects.filter(caretaker_id=p.user_id).exclude(status="CANCELLED")
            s = summary(qs)
            rows.append({
                "caretaker": p.user_id,
                "caretaker_name": p.user.get_full_name() or p.user.email,
                "employee_code": p.employee_code,
                "upi_id": p.upi_id or None,
                "has_bank": bool(p.bank_account_number),
                **s,
            })
        rows.sort(key=lambda r: Decimal(r["pending_amount"]), reverse=True)
        total = CaretakerPayout.objects.filter(
            caretaker_id__in=[r["caretaker"] for r in rows]).exclude(status="CANCELLED")
        return Response({"success": True, "summary": summary(total), "data": rows})


# ---------- RazorpayX: pay the caretaker's UPI / bank from the agency account ----------

def razorpayx_ready():
    return bool(settings.RAZORPAY_KEY_ID and settings.RAZORPAY_KEY_SECRET
                and getattr(settings, "RAZORPAYX_ACCOUNT_NUMBER", ""))


def _razorpayx(method, path, body=None, idempotency=None):
    import requests
    headers = {"Content-Type": "application/json"}
    if idempotency:
        headers["X-Payout-Idempotency"] = idempotency
    r = requests.request(
        method, f"https://api.razorpay.com/v1{path}", json=body,
        auth=(settings.RAZORPAY_KEY_ID, settings.RAZORPAY_KEY_SECRET),
        headers=headers, timeout=30)
    try:
        data = r.json()
    except ValueError:
        data = {}
    if r.status_code >= 400:
        err = (data.get("error") or {}).get("description") or r.text[:200]
        raise ValueError(err)
    return data


def _apply_gateway_status(payout, data):
    payout.razorpay_payout_id = data.get("id") or payout.razorpay_payout_id
    payout.gateway_status = (data.get("status") or "")[:30]
    if payout.gateway_status == "processed":
        payout.status = "PAID"
        payout.payment_reference = data.get("utr") or payout.razorpay_payout_id
        payout.paid_at = timezone.now()
    payout.save()
    if payout.status == "PAID":
        notify_paid(payout)


class RazorpayXPayAPIView(APIView):
    """Admin: send the money with RazorpayX to the caretaker's UPI id
    (or bank account). Needs RAZORPAYX_ACCOUNT_NUMBER in .env."""
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role not in ADMIN_ROLES:
            return _fail("Only Admin can pay.", status.HTTP_403_FORBIDDEN)
        payout = get_object_or_404(CaretakerPayout, id=read_id(request.data, "payout_id"))
        from .team import in_team
        if not in_team(request.user, payout.caretaker_id):
            return _fail("This caretaker is not in your team.", status.HTTP_403_FORBIDDEN)
        if payout.status != "PENDING":
            return _fail("Only pending payments can be paid.")
        if payout.razorpay_payout_id and payout.gateway_status not in ("rejected", "failed", "reversed", "cancelled"):
            return _fail("This payment is already sent. Refresh its status.")
        if not razorpayx_ready():
            return _fail("RazorpayX is not set up on the server. Pay by UPI QR "
                         "and enter the UTR, or add RAZORPAYX_ACCOUNT_NUMBER.")
        user = payout.caretaker
        profile = getattr(user, "caretaker_profile", None)
        name = user.get_full_name() or user.email
        contact = {"name": name[:50], "email": user.email,
                   "contact": user.phone or "", "type": "employee",
                   "reference_id": f"caretaker-{user.id}"}
        if profile and profile.upi_id:
            fund = {"account_type": "vpa", "vpa": {"address": profile.upi_id},
                    "contact": contact}
            mode = "UPI"
        elif profile and profile.bank_account_number and profile.bank_ifsc:
            fund = {"account_type": "bank_account",
                    "bank_account": {"name": (profile.bank_account_holder or name)[:120],
                                     "ifsc": profile.bank_ifsc,
                                     "account_number": profile.bank_account_number},
                    "contact": contact}
            mode = "IMPS"
        else:
            return _fail("The caretaker has not added a UPI id or bank account.")
        body = {
            "account_number": settings.RAZORPAYX_ACCOUNT_NUMBER,
            "amount": int(payout.amount * 100),
            "currency": "INR",
            "mode": mode,
            "purpose": "payout",
            "fund_account": fund,
            "queue_if_low_balance": True,
            "reference_id": f"payout-{payout.id}",
            "narration": "Caretaker payout",
        }
        try:
            data = _razorpayx("POST", "/payouts", body,
                              idempotency=f"caretaker-payout-{payout.id}-{payout.updated_at.timestamp():.0f}")
        except Exception as exc:
            return _fail(f"RazorpayX: {exc}")
        payout.payment_method = "RAZORPAYX"
        payout.paid_by = request.user
        _apply_gateway_status(payout, data)
        return Response({"success": True,
                         "message": "Payment sent." if payout.status == "PAID"
                         else f"Payment is {payout.gateway_status}. It will show Paid once processed.",
                         "data": CaretakerPayoutSerializer(payout, context={"request": request}).data})


class RazorpayXStatusAPIView(APIView):
    """Admin: re-check a RazorpayX payout; marks PAID when processed."""
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role not in ADMIN_ROLES:
            return _fail("Only Admin.", status.HTTP_403_FORBIDDEN)
        payout = get_object_or_404(CaretakerPayout, id=read_id(request.data, "payout_id"))
        if not payout.razorpay_payout_id:
            return _fail("This payment was not sent with RazorpayX.")
        if payout.status == "PAID":
            return Response({"success": True, "message": "Already paid.",
                             "data": CaretakerPayoutSerializer(payout, context={"request": request}).data})
        try:
            data = _razorpayx("GET", f"/payouts/{payout.razorpay_payout_id}")
        except Exception as exc:
            return _fail(f"RazorpayX: {exc}")
        _apply_gateway_status(payout, data)
        return Response({"success": True, "message": f"Status: {payout.gateway_status}",
                         "data": CaretakerPayoutSerializer(payout, context={"request": request}).data})
