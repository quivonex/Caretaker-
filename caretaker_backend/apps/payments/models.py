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

    is_active = models.BooleanField(default=True)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "payments"
        ordering = ["-created_at"]

    def __str__(self):
        return f"Payment #{self.id} - {self.customer.email}"