from django.db import models
from django.conf import settings


class Payment(models.Model):

    PAYMENT_METHOD_CHOICES = [
        ("CASH", "Cash"),
        ("UPI", "UPI"),
        ("CARD", "Card"),
        ("NET_BANKING", "Net Banking"),
        ("WALLET", "Wallet"),
        ("OTHER", "Other"),
    ]

    STATUS_CHOICES = [
        ("PENDING", "Pending"),
        ("SUCCESS", "Success"),
        ("FAILED", "Failed"),
        ("REFUND_PENDING", "Refund Pending"),
        ("REFUNDED", "Refunded"),
    ]

    customer = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.PROTECT,
        related_name="payments",
        limit_choices_to={"role": "CUSTOMER"}
    )

    care_request = models.ForeignKey(
        "care_requests.CareRequest",
        on_delete=models.PROTECT,
        null=True,
        blank=True,
        related_name="payments"
    )

    subscription = models.ForeignKey(
        "subscriptions.CustomerSubscription",
        on_delete=models.PROTECT,
        null=True,
        blank=True,
        related_name="payments"
    )

    equipment_request = models.ForeignKey(
        "equipment.EquipmentRequest",
        on_delete=models.PROTECT,
        null=True,
        blank=True,
        related_name="payments"
    )

    amount = models.DecimalField(
        max_digits=10,
        decimal_places=2
    )

    payment_method = models.CharField(
        max_length=20,
        choices=PAYMENT_METHOD_CHOICES,
        default="OTHER"
    )

    status = models.CharField(
        max_length=20,
        choices=STATUS_CHOICES,
        default="PENDING"
    )

    transaction_id = models.CharField(
        max_length=150,
        unique=True,
        null=True,
        blank=True
    )

    # Razorpay order id (order_xxx). Set when paying online.
    gateway_order_id = models.CharField(
        max_length=100,
        unique=True,
        null=True,
        blank=True
    )

    gateway_payment_id = models.CharField(
        max_length=150,
        blank=True,
        null=True
    )

    verification_reference = models.CharField(
        max_length=150,
        blank=True,
        null=True
    )

    verified_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="verified_payments"
    )

    verified_at = models.DateTimeField(
        null=True,
        blank=True
    )

    refund_reference = models.CharField(
        max_length=150,
        blank=True,
        null=True
    )

    refund_reason = models.TextField(
        blank=True,
        null=True
    )

    notes = models.TextField(
        blank=True,
        null=True
    )

    # UPI payment straight to the caretaker admin (care / instruments).
    paid_to = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="received_payments",
    )
    # UTR / UPI reference number the customer typed after paying.
    utr_number = models.CharField(max_length=50, blank=True, default="")
    utr_key = models.CharField(
        max_length=50, null=True, blank=True, unique=True)
    payment_screenshot = models.ImageField(
        upload_to="payments/screenshots/%Y/%m/", null=True, blank=True)

    is_active = models.BooleanField(default=True)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "payments"
        ordering = ["-created_at"]

    def save(self, *args, **kwargs):
        self.utr_key = (
            self.utr_number.strip().upper()
            if self.utr_number and self.status != "FAILED" else None
        )
        update_fields = kwargs.get("update_fields")
        if update_fields is not None:
            kwargs["update_fields"] = set(update_fields) | {"utr_key"}
        super().save(*args, **kwargs)

    def __str__(self):
        return f"Payment #{self.id} - {self.customer.email}"


class CommissionSetting(models.Model):
    """Super admin's commission percentages (single row, id=1)."""

    care_commission_percent = models.DecimalField(
        max_digits=5, decimal_places=2, default=2)
    equipment_sell_commission_percent = models.DecimalField(
        max_digits=5, decimal_places=2, default=2)
    equipment_rent_commission_percent = models.DecimalField(
        max_digits=5, decimal_places=2, default=2)
    updated_by = models.ForeignKey(
        settings.AUTH_USER_MODEL, on_delete=models.SET_NULL,
        null=True, blank=True, related_name="+")
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "commission_settings"

    @classmethod
    def current(cls):
        obj, _ = cls.objects.get_or_create(pk=1)
        return obj

    def percent_for(self, source):
        return {
            "CARE": self.care_commission_percent,
            "EQUIPMENT_SELL": self.equipment_sell_commission_percent,
            "EQUIPMENT_RENT": self.equipment_rent_commission_percent,
        }[source]


class Commission(models.Model):
    """What a caretaker admin owes the super admin for a customer payment
    they received (care center booking, instrument sale or rent). Created
    automatically when that payment is confirmed; paid via Razorpay."""

    SOURCE_CHOICES = [
        ("CARE", "Care center booking"),
        ("EQUIPMENT_SELL", "Instrument sale"),
        ("EQUIPMENT_RENT", "Instrument rent"),
    ]
    STATUS_CHOICES = [
        ("DUE", "Due"),
        ("PAID", "Paid"),
        ("WAIVED", "Waived"),
    ]

    payer = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.PROTECT,
        related_name="commissions",
    )
    source = models.CharField(max_length=20, choices=SOURCE_CHOICES)
    payment = models.OneToOneField(
        Payment, on_delete=models.PROTECT, related_name="commission")
    care_request = models.ForeignKey(
        "care_requests.CareRequest", on_delete=models.SET_NULL,
        null=True, blank=True, related_name="commissions")
    equipment_request = models.ForeignKey(
        "equipment.EquipmentRequest", on_delete=models.SET_NULL,
        null=True, blank=True, related_name="commissions")
    base_amount = models.DecimalField(max_digits=10, decimal_places=2)
    percent = models.DecimalField(max_digits=5, decimal_places=2)
    amount = models.DecimalField(max_digits=10, decimal_places=2)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default="DUE")

    # Razorpay order that pays this (one order can pay several commissions).
    gateway_order_id = models.CharField(max_length=100, blank=True, db_index=True)
    gateway_payment_id = models.CharField(max_length=150, blank=True)
    paid_at = models.DateTimeField(null=True, blank=True)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "commissions"
        ordering = ["-created_at"]

    def __str__(self):
        return f"Commission #{self.id} - {self.payer.email} - {self.amount}"

    @property
    def reference(self):
        if self.care_request_id:
            return f"Care request #{self.care_request_id}"
        if self.equipment_request_id:
            return f"Instrument {self.equipment_request.request_number}"
        return f"Payment #{self.payment_id}"


class CommissionOrder(models.Model):
    """A Razorpay order for one commission payment attempt."""

    STATUS_CHOICES = [
        ("PENDING", "Pending"),
        ("PAID", "Paid"),
    ]

    order_id = models.CharField(max_length=100, unique=True)
    payer = models.ForeignKey(
        settings.AUTH_USER_MODEL, on_delete=models.PROTECT,
        related_name="commission_orders")
    amount = models.DecimalField(max_digits=10, decimal_places=2)
    commission_ids = models.JSONField(default=list)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default="PENDING")
    already_paid = models.BooleanField(default=False)
    gateway_payment_id = models.CharField(max_length=150, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "commission_orders"
        ordering = ["-created_at"]
