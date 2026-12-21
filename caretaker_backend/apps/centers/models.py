from django.conf import settings
from django.db import models


class CareCenter(models.Model):
    """A caretaker admin's care center, where a patient can stay instead
    of getting a caretaker at home. One record per caretaker admin.

    The record is also kept when the admin has no center
    (has_center = False): its upi_id / upi_qr is where customers pay
    the admin for home care and instruments."""

    owner = models.OneToOneField(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="care_center",
        limit_choices_to={"role": "CARETAKER_ADMIN"},
    )
    has_center = models.BooleanField(default=False)

    name = models.CharField(max_length=150, blank=True)
    description = models.TextField(blank=True)
    address = models.TextField(blank=True)
    city = models.CharField(max_length=100, blank=True)
    district = models.ForeignKey(
        "locations.District", on_delete=models.SET_NULL,
        null=True, blank=True, related_name="care_centers")
    pincode = models.CharField(max_length=6, blank=True)
    phone = models.CharField(max_length=15, blank=True)
    photo = models.ImageField(upload_to="centers/photo/", null=True, blank=True)
    # Number of beds / patients the center can keep.
    capacity = models.PositiveIntegerField(null=True, blank=True)

    # List of facilities. Each item is a string ("AC room") or
    # {"name": "Physiotherapy", "rate": "300", "unit": "DAY"}.
    facilities = models.JSONField(default=list, blank=True)

    # Rates for keeping a patient at the center.
    daily_rate = models.DecimalField(max_digits=10, decimal_places=2, null=True, blank=True)
    monthly_rate = models.DecimalField(max_digits=10, decimal_places=2, null=True, blank=True)

    # Where customers pay the caretaker admin (UPI, no Razorpay).
    upi_id = models.CharField(max_length=100, blank=True)
    upi_qr = models.ImageField(upload_to="centers/upi_qr/", null=True, blank=True)

    is_active = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "care_centers"
        ordering = ["name"]

    def __str__(self):
        return self.name or f"Center of {self.owner.email}"

    def stay_amount(self, days, care_basis="DAILY"):
        """Price for keeping a patient [days] days at this center."""
        from decimal import Decimal
        import math
        days = max(int(days or 1), 1)
        if care_basis == "MONTHLY" and self.monthly_rate:
            return (self.monthly_rate * math.ceil(days / 30)).quantize(Decimal("0.01"))
        if self.daily_rate:
            return (self.daily_rate * days).quantize(Decimal("0.01"))
        if self.monthly_rate:
            return (self.monthly_rate * math.ceil(days / 30)).quantize(Decimal("0.01"))
        return None
