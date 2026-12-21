from django.conf import settings
from django.db import models


class EquipmentItem(models.Model):
    """An instrument a caretaker admin (or the super admin) sells or
    rents out. Customers see the catalog with prices."""

    MODE_CHOICES = [
        ("SELL", "For sale"),
        ("RENT", "For rent"),
        ("BOTH", "Sale and rent"),
    ]
    RENT_BASIS_CHOICES = [
        ("DAILY", "Per day"),
        ("MONTHLY", "Per month"),
    ]

    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="equipment_items",
    )
    name = models.CharField(max_length=150)
    description = models.TextField(blank=True)
    image = models.ImageField(upload_to="equipment/items/", null=True, blank=True)
    mode = models.CharField(max_length=10, choices=MODE_CHOICES, default="RENT")
    sell_price = models.DecimalField(max_digits=10, decimal_places=2, null=True, blank=True)
    rent_basis = models.CharField(
        max_length=10, choices=RENT_BASIS_CHOICES, default="DAILY")
    rent_price = models.DecimalField(max_digits=10, decimal_places=2, null=True, blank=True)
    # Refundable deposit for rented items (shown to the customer).
    deposit = models.DecimalField(max_digits=10, decimal_places=2, default=0)
    stock = models.PositiveIntegerField(default=1)
    is_active = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "equipment_items"
        ordering = ["name"]

    def __str__(self):
        return self.name

    @property
    def can_sell(self):
        return self.mode in ("SELL", "BOTH") and self.sell_price is not None

    @property
    def can_rent(self):
        return self.mode in ("RENT", "BOTH") and self.rent_price is not None

    def price_for(self, request_type, quantity, days):
        """(unit_price, total) for a request. Rent: per day x days, or per
        month x months (30 days, rounded up)."""
        import math
        from decimal import Decimal
        quantity = max(int(quantity or 1), 1)
        if request_type == "PURCHASE":
            unit = self.sell_price
            total = unit * quantity
        else:
            unit = self.rent_price
            days = max(int(days or 1), 1)
            periods = math.ceil(days / 30) if self.rent_basis == "MONTHLY" else days
            total = unit * quantity * periods
        return unit, Decimal(total).quantize(Decimal("0.01"))


class EquipmentRequest(models.Model):
    """A customer asks for a medical instrument (wheelchair, oxygen
    concentrator, hospital bed ...). Every request goes to the
    caretaker admin, who approves, delivers and later collects it."""

    STATUS_CHOICES = [
        ("PENDING", "Pending"),
        ("APPROVED", "Approved"),
        ("DELIVERED", "Delivered"),
        ("RETURNED", "Returned"),
        ("CANCELLED", "Cancelled"),
        ("REJECTED", "Rejected"),
    ]

    REQUEST_TYPE_CHOICES = [
        ("RENT", "Rent"),
        ("PURCHASE", "Purchase"),
    ]

    request_number = models.CharField(max_length=50, unique=True, blank=True)

    customer = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.PROTECT,
        related_name="equipment_requests",
        limit_choices_to={"role": "CUSTOMER"},
    )
    patient = models.ForeignKey(
        "patients.Patient",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="equipment_requests",
    )
    address = models.ForeignKey(
        "customers.CustomerAddress",
        on_delete=models.PROTECT,
        related_name="equipment_requests",
    )

    # Catalog item (new flow). Old requests only have equipment_name.
    item = models.ForeignKey(
        EquipmentItem,
        on_delete=models.PROTECT,
        null=True,
        blank=True,
        related_name="requests",
    )
    equipment_name = models.CharField(max_length=150)
    quantity = models.PositiveIntegerField(default=1)
    request_type = models.CharField(
        max_length=20, choices=REQUEST_TYPE_CHOICES, default="RENT"
    )
    rent_basis = models.CharField(
        max_length=10, choices=EquipmentItem.RENT_BASIS_CHOICES, blank=True)
    # Price from the catalog when the request was made.
    unit_price = models.DecimalField(max_digits=10, decimal_places=2, null=True, blank=True)
    total_amount = models.DecimalField(max_digits=10, decimal_places=2, null=True, blank=True)
    required_from = models.DateField()
    duration_days = models.PositiveIntegerField(default=1)
    notes = models.TextField(blank=True, null=True)

    status = models.CharField(
        max_length=20, choices=STATUS_CHOICES, default="PENDING"
    )
    # Set by the admin; the customer can pay this amount.
    quoted_amount = models.DecimalField(
        max_digits=10, decimal_places=2, null=True, blank=True
    )
    admin_notes = models.TextField(blank=True, null=True)
    handled_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="handled_equipment_requests",
    )

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "equipment_requests"
        ordering = ["-created_at"]

    def save(self, *args, **kwargs):
        if not self.request_number:
            from django.utils import timezone
            self.request_number = (
                f"EQR-{timezone.now().strftime('%Y%m%d%H%M%S%f')}"
            )
        super().save(*args, **kwargs)

    def __str__(self):
        return f"{self.request_number} - {self.equipment_name}"
