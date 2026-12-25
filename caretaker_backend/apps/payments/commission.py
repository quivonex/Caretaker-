"""Super admin commission.

Money flow:
  customer --UPI--> caretaker admin          (Payment, paid_to = admin)
  caretaker admin --Razorpay--> super admin  (Commission, X% of that payment)
  caretaker admin --UPI--> caretaker         (CaretakerPayout)

A Commission is created when a customer payment to a caretaker admin is
confirmed (status SUCCESS) and it is for a care center booking, an
instrument sale or an instrument rent. Percentages come from
CommissionSetting (super admin can change them, default 2%)."""
import uuid
from decimal import Decimal

from django.db import IntegrityError, transaction
from django.db.models import Sum
from django.db.models.signals import post_save
from django.dispatch import receiver
from django.shortcuts import get_object_or_404
from django.utils import timezone
from rest_framework import serializers, status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import Commission, CommissionOrder, CommissionSetting, Payment


def commission_source(payment):
    if payment.care_request_id:
        if payment.care_request.care_location == "CENTER":
            return "CARE"
        return None
    if payment.equipment_request_id and payment.equipment_request.item_id:
        return ("EQUIPMENT_SELL" if payment.equipment_request.request_type == "PURCHASE"
                else "EQUIPMENT_RENT")
    return None


@receiver(post_save, sender=Payment, dispatch_uid="commission_on_payment_success")
def create_commission(sender, instance, **kwargs):
    if instance.status != "SUCCESS" or not instance.paid_to_id:
        return
    if instance.paid_to.role != "CARETAKER_ADMIN":
        return  # money already with the super admin
    if Commission.objects.filter(payment=instance).exists():
        return
    source = commission_source(instance)
    if source is None:
        return
    percent = CommissionSetting.current().percent_for(source)
    amount = (instance.amount * percent / Decimal("100")).quantize(Decimal("0.01"))
    if amount <= 0:
        return
    try:
        Commission.objects.create(
            payer_id=instance.paid_to_id, source=source, payment=instance,
            care_request_id=instance.care_request_id,
            equipment_request_id=instance.equipment_request_id,
            base_amount=instance.amount, percent=percent, amount=amount)
    except IntegrityError:
        raise


# ---------- serializers ----------
class CommissionSettingSerializer(serializers.ModelSerializer):
    updated_by_email = serializers.EmailField(
        source="updated_by.email", read_only=True, default=None)

    class Meta:
        model = CommissionSetting
        fields = ["care_commission_percent", "equipment_sell_commission_percent",
                  "equipment_rent_commission_percent", "updated_by_email", "updated_at"]

    def validate(self, attrs):
        for key, value in attrs.items():
            if value is not None and not Decimal("0") <= value <= Decimal("100"):
                raise serializers.ValidationError({key: "Percent must be 0 to 100."})
        return attrs


class CommissionSerializer(serializers.ModelSerializer):
    source_label = serializers.CharField(source="get_source_display", read_only=True)
    status_label = serializers.CharField(source="get_status_display", read_only=True)
    reference = serializers.CharField(read_only=True)
    payer_name = serializers.SerializerMethodField()
    payer_email = serializers.EmailField(source="payer.email", read_only=True)
    customer_name = serializers.SerializerMethodField()

    class Meta:
        model = Commission
        fields = ["id", "payer", "payer_name", "payer_email", "source", "source_label",
                  "reference", "payment", "care_request", "equipment_request",
                  "customer_name", "base_amount", "percent", "amount", "status",
                  "status_label", "gateway_order_id", "gateway_payment_id",
                  "paid_at", "created_at"]

    def get_payer_name(self, obj):
        return obj.payer.get_full_name() or obj.payer.email

    def get_customer_name(self, obj):
        c = obj.payment.customer
        return c.get_full_name() or c.email


def commission_summary(qs):
    def total(st):
        return str((qs.filter(status=st).aggregate(s=Sum("amount"))["s"]
                    or Decimal("0")).quantize(Decimal("0.01")))
    return {"due_amount": total("DUE"), "paid_amount": total("PAID"),
            "due_count": qs.filter(status="DUE").count(),
            "paid_count": qs.filter(status="PAID").count()}


def _fail(message, code=status.HTTP_400_BAD_REQUEST, errors=None):
    body = {"success": False, "message": message}
    if errors:
        body["errors"] = errors
    return Response(body, status=code)


# ---------- settings (super admin) ----------
class CommissionSettingsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        if request.user.role not in ("SUPER_ADMIN", "CARETAKER_ADMIN"):
            return _fail("Only Admin.", status.HTTP_403_FORBIDDEN)
        return Response({"success": True,
                         "data": CommissionSettingSerializer(CommissionSetting.current()).data})

    post = get


class UpdateCommissionSettingsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "SUPER_ADMIN":
            return _fail("Only Super Admin can change commission.", status.HTTP_403_FORBIDDEN)
        setting = CommissionSetting.current()
        serializer = CommissionSettingSerializer(setting, data=request.data, partial=True)
        if not serializer.is_valid():
            return _fail("Validation failed.", errors=serializer.errors)
        serializer.save(updated_by=request.user)
        return Response({"success": True, "message": "Commission updated. New payments use it.",
                         "data": serializer.data})


# ---------- lists ----------
def _filtered(request, qs):
    p = request.query_params if request.method == "GET" else request.data
    if p.get("status"):
        qs = qs.filter(status=str(p["status"]).upper())
    if p.get("source"):
        qs = qs.filter(source=str(p["source"]).upper())
    return qs


class MyCommissionsAPIView(APIView):
    """Caretaker admin: commission I owe (status DUE) and paid."""
    permission_classes = [IsAuthenticated]

    def get(self, request):
        if request.user.role != "CARETAKER_ADMIN":
            return _fail("Only Caretaker Admin.", status.HTTP_403_FORBIDDEN)
        qs = Commission.objects.filter(payer=request.user).select_related(
            "payer", "payment__customer", "equipment_request")
        return Response({"success": True, "summary": commission_summary(qs),
                         "data": CommissionSerializer(_filtered(request, qs), many=True).data})

    post = get


class AllCommissionsAPIView(APIView):
    """Super admin: all commission. Filters: status, source, payer_id."""
    permission_classes = [IsAuthenticated]

    def get(self, request):
        if request.user.role != "SUPER_ADMIN":
            return _fail("Only Super Admin.", status.HTTP_403_FORBIDDEN)
        qs = Commission.objects.select_related("payer", "payment__customer", "equipment_request")
        p = request.query_params if request.method == "GET" else request.data
        if p.get("payer_id"):
            qs = qs.filter(payer_id=p["payer_id"])
        qs = _filtered(request, qs)
        return Response({"success": True, "summary": commission_summary(qs),
                         "data": CommissionSerializer(qs, many=True).data})

    post = get


# ---------- pay via Razorpay (caretaker admin -> super admin) ----------
class CommissionCreateOrderAPIView(APIView):
    """{commission_ids: [..]} (empty / missing = all DUE)."""
    permission_classes = [IsAuthenticated]

    def post(self, request):
        from . import razorpay_service as rzp
        if request.user.role != "CARETAKER_ADMIN":
            return _fail("Only Caretaker Admin pays commission.", status.HTTP_403_FORBIDDEN)
        if not rzp.is_configured():
            return _fail("Online payment is not available right now.",
                         status.HTTP_503_SERVICE_UNAVAILABLE)
        qs = Commission.objects.filter(payer=request.user, status="DUE")
        ids = request.data.get("commission_ids")
        if isinstance(ids, str):
            ids = [x for x in ids.replace("[", "").replace("]", "").split(",") if x.strip()]
        if ids:
            qs = qs.filter(id__in=ids)
        rows = list(qs)
        if not rows:
            return _fail("No commission is due.")
        total = sum((c.amount for c in rows), Decimal("0"))
        receipt = f"COM-{uuid.uuid4().hex[:16].upper()}"
        try:
            order = rzp.get_client().order.create(data={
                "amount": rzp.to_paise(total),
                "currency": rzp.settings.RAZORPAY_CURRENCY,
                "receipt": receipt,
                "notes": {"kind": "commission",
                          "commission_ids": ",".join(str(c.id) for c in rows)},
            })
        except Exception:
            return _fail("Could not start the payment. Please try again.",
                         status.HTTP_502_BAD_GATEWAY)
        with transaction.atomic():
            CommissionOrder.objects.create(
                order_id=order["id"], payer=request.user, amount=total,
                commission_ids=[c.id for c in rows])
            Commission.objects.filter(id__in=[c.id for c in rows]).update(
                gateway_order_id=order["id"], updated_at=timezone.now())
        user = request.user
        return Response({"success": True, "message": "Razorpay order created.", "data": {
            "commission_ids": [c.id for c in rows],
            "key_id": rzp.settings.RAZORPAY_KEY_ID,
            "order_id": order["id"],
            "amount": rzp.to_paise(total),
            "currency": rzp.settings.RAZORPAY_CURRENCY,
            "name": rzp.settings.RAZORPAY_DISPLAY_NAME,
            "description": f"Commission ({len(rows)})",
            "prefill": {"name": user.get_full_name(), "email": user.email,
                        "contact": user.phone or ""},
        }}, status=status.HTTP_201_CREATED)


def mark_commissions_paid(order_id, gateway_payment_id):
    with transaction.atomic():
        order = CommissionOrder.objects.select_for_update().filter(
            order_id=order_id).first()
        if order is None:
            return 0
        if order.status == "PAID":
            order.already_paid = True
            order.save(update_fields=["already_paid", "updated_at"])
            return 0
        rows = Commission.objects.select_for_update().filter(
            id__in=order.commission_ids)
        due = rows.filter(status="DUE")
        count = due.update(status="PAID", gateway_payment_id=gateway_payment_id or "",
                           paid_at=timezone.now(), updated_at=timezone.now())
        order.status = "PAID"
        order.gateway_payment_id = gateway_payment_id or ""
        order.already_paid = (count == 0 and rows.exists())
        order.save(update_fields=[
            "status", "gateway_payment_id", "already_paid", "updated_at"])
    if order.already_paid:
        from apps.notifications.signals import notify
        from apps.accounts.models import User
        ids = list(User.objects.filter(
            role="SUPER_ADMIN", is_active=True).values_list("id", flat=True))
        if ids:
            notify(ids, "Commission already paid",
                   f"Commission order {order_id} was already paid.",
                   "PAYMENT", order.id)
    return count


class CommissionVerifyAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        from . import razorpay_service as rzp
        if request.user.role != "CARETAKER_ADMIN":
            return _fail("Only Caretaker Admin pays commission.", status.HTTP_403_FORBIDDEN)
        order_id = request.data.get("razorpay_order_id")
        payment_id = request.data.get("razorpay_payment_id")
        signature = request.data.get("razorpay_signature")
        if not (order_id and payment_id and signature):
            return _fail("razorpay_order_id, razorpay_payment_id and razorpay_signature are required.")
        if not CommissionOrder.objects.filter(
                order_id=order_id, payer=request.user).exists():
            return _fail("Order not found.", status.HTTP_404_NOT_FOUND)
        try:
            valid = rzp.signature_is_valid(order_id, payment_id, signature)
        except rzp.RazorpayNotConfigured as exc:
            return _fail(str(exc), status.HTTP_503_SERVICE_UNAVAILABLE)
        if not valid:
            return _fail("Payment verification failed.")
        mark_commissions_paid(order_id, payment_id)
        order = CommissionOrder.objects.filter(
            order_id=order_id, payer=request.user).first()
        qs = Commission.objects.filter(id__in=order.commission_ids)
        return Response({"success": True, "message": "Commission paid.",
                         "data": CommissionSerializer(qs, many=True).data})


class MarkCommissionAPIView(APIView):
    """Super admin: mark commission PAID by hand (paid outside Razorpay)
    or WAIVED. {commission_id, status PAID|WAIVED, reference}"""
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "SUPER_ADMIN":
            return _fail("Only Super Admin.", status.HTTP_403_FORBIDDEN)
        row = get_object_or_404(Commission, id=request.data.get("commission_id"))
        new = str(request.data.get("status") or "").upper()
        if new not in ("PAID", "WAIVED", "DUE"):
            return _fail("status must be PAID, WAIVED or DUE.")
        row.status = new
        if new == "PAID":
            row.paid_at = timezone.now()
            row.gateway_payment_id = request.data.get("reference") or row.gateway_payment_id
        row.save()
        return Response({"success": True, "message": "Commission updated.",
                         "data": CommissionSerializer(row).data})
