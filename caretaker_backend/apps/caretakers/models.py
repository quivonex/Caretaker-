
from django.db import models
from django.conf import settings
from apps.locations.models import LocationState, District, Taluka, Village


class CaretakerProfile(models.Model):

    GENDER_CHOICES = [
        ("MALE", "Male"),
        ("FEMALE", "Female"),
        ("OTHER", "Other"),
    ]

    VERIFICATION_CHOICES = [
        ("PENDING", "Pending"),
        ("VERIFIED", "Verified"),
        ("REJECTED", "Rejected"),
    ]

    user = models.OneToOneField(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="caretaker_profile"
    )

    employee_code = models.CharField(max_length=50, unique=True)

    date_of_birth = models.DateField(null=True, blank=True)
    gender = models.CharField(
        max_length=10,
        choices=GENDER_CHOICES,
        blank=True
    )

    profile_photo = models.ImageField(
        upload_to="caretakers/profile/",
        null=True,
        blank=True
    )

    address = models.TextField(blank=True)

    state = models.ForeignKey(
        LocationState,
        on_delete=models.SET_NULL,
        null=True,
        blank=True
    )

    district = models.ForeignKey(
        District,
        on_delete=models.SET_NULL,
        null=True,
        blank=True
    )

    taluka = models.ForeignKey(
        Taluka,
        on_delete=models.SET_NULL,
        null=True,
        blank=True
    )

    village = models.ForeignKey(
        Village,
        on_delete=models.SET_NULL,
        null=True,
        blank=True
    )

    pincode = models.CharField(max_length=6, blank=True)

    qualification = models.CharField(max_length=150, blank=True)
    experience_years = models.PositiveIntegerField(default=0)
    skills = models.TextField(blank=True)
    languages = models.CharField(max_length=255, blank=True)

    emergency_contact_name = models.CharField(max_length=150, blank=True)
    emergency_contact_number = models.CharField(max_length=15, blank=True)

    joining_date = models.DateField(null=True, blank=True)

    # Bank details for salary / payouts (filled by the caretaker).
    bank_account_holder = models.CharField(max_length=150, blank=True)
    bank_name = models.CharField(max_length=150, blank=True)
    bank_account_number = models.CharField(max_length=30, blank=True)
    bank_ifsc = models.CharField(max_length=11, blank=True)
    upi_id = models.CharField(max_length=100, blank=True)
    # Picture of the caretaker's UPI QR code; the admin scans it to pay.
    upi_qr = models.ImageField(upload_to="caretakers/upi_qr/", null=True, blank=True)

    # Identity and background checks.
    aadhaar_number = models.CharField(
        max_length=12, blank=True, null=True, unique=True)
    # Police "non-criminal" (character) certificate.
    police_certificate = models.FileField(
        upload_to="caretakers/police_certificate/", null=True, blank=True)
    police_certificate_number = models.CharField(max_length=100, blank=True)
    # False = non addict.
    is_addicted = models.BooleanField(default=False)

    # The caretaker admin who registered this caretaker ("under" them).
    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="registered_caretakers"
    )

    verification_status = models.CharField(
        max_length=15,
        choices=VERIFICATION_CHOICES,
        default="PENDING"
    )

    is_active = models.BooleanField(default=True)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "caretaker_profiles"
        ordering = ["-created_at"]

    def __str__(self):
        return f"{self.employee_code} - {self.user.email}"

    @property
    def age(self):
        if not self.date_of_birth:
            return None
        from datetime import date
        today = date.today()
        dob = self.date_of_birth
        return today.year - dob.year - ((today.month, today.day) < (dob.month, dob.day))


class CaretakerPayout(models.Model):
    """Money the agency owes / paid to a caretaker for a job.

    A PENDING payout is created automatically when an assignment is
    completed (amount = care request amount x CARETAKER_SHARE_PERCENT).
    The admin can change the amount and marks it PAID with a reference."""

    STATUS_CHOICES = [
        ("PENDING", "Pending"),
        ("PAID", "Paid"),
        ("CANCELLED", "Cancelled"),
    ]

    caretaker = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.PROTECT,
        related_name="payouts",
        limit_choices_to={"role": "CARETAKER"},
    )
    assignment = models.OneToOneField(
        "assignments.Assignment",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="payout",
    )
    amount = models.DecimalField(max_digits=10, decimal_places=2)
    description = models.CharField(max_length=255, blank=True)
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default="PENDING")
    payment_reference = models.CharField(max_length=150, blank=True)
    # Caretaker asked the admin for this payment.
    requested_at = models.DateTimeField(null=True, blank=True)
    # How it was paid: UPI (QR / UPI app), BANK, CASH, RAZORPAYX.
    payment_method = models.CharField(max_length=20, blank=True)
    # RazorpayX payout id and its last status (queued, processing, processed ...).
    razorpay_payout_id = models.CharField(max_length=60, blank=True)
    gateway_status = models.CharField(max_length=30, blank=True)
    paid_at = models.DateTimeField(null=True, blank=True)
    paid_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="caretaker_payouts_made",
    )
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "caretaker_payouts"
        constraints = [
            models.CheckConstraint(
                condition=models.Q(amount__gt=0),
                name="caretaker_payout_amount_positive",
            ),
        ]
        ordering = ["-created_at"]

    def __str__(self):
        return f"Payout #{self.id} - {self.caretaker.email} - {self.amount}"
