from django.db import models
from django.conf import settings


class Patient(models.Model):

    GENDER_CHOICES = (
        ("MALE", "Male"),
        ("FEMALE", "Female"),
        ("OTHER", "Other"),
    )

    RELATIONSHIP_CHOICES = (
        ("SELF", "Self"),
        ("FATHER", "Father"),
        ("MOTHER", "Mother"),
        ("HUSBAND", "Husband"),
        ("WIFE", "Wife"),
        ("SON", "Son"),
        ("DAUGHTER", "Daughter"),
        ("GRANDFATHER", "Grandfather"),
        ("GRANDMOTHER", "Grandmother"),
        ("OTHER", "Other"),
    )

    BLOOD_GROUP_CHOICES = (
        ("A+", "A+"),
        ("A-", "A-"),
        ("B+", "B+"),
        ("B-", "B-"),
        ("AB+", "AB+"),
        ("AB-", "AB-"),
        ("O+", "O+"),
        ("O-", "O-"),
        ("UNKNOWN", "Unknown"),
    )

    customer = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="patients"
    )

    patient_name = models.CharField(max_length=150)

    # Either date_of_birth or age is filled in the patient form.
    date_of_birth = models.DateField(null=True, blank=True)
    age = models.PositiveIntegerField(null=True, blank=True)

    gender = models.CharField(
        max_length=10,
        choices=GENDER_CHOICES
    )

    relationship = models.CharField(
        max_length=20,
        choices=RELATIONSHIP_CHOICES,
        default="OTHER"
    )

    phone = models.CharField(
        max_length=15,
        blank=True,
        null=True
    )

    blood_group = models.CharField(
        max_length=10,
        choices=BLOOD_GROUP_CHOICES,
        default="UNKNOWN"
    )

    medical_condition = models.TextField(
        blank=True,
        null=True
    )

    allergies = models.TextField(
        blank=True,
        null=True
    )

    special_instructions = models.TextField(
        blank=True,
        null=True
    )

    # The patient's own doctor.
    doctor_name = models.CharField(max_length=150, blank=True)
    doctor_phone = models.CharField(max_length=15, blank=True)
    doctor_hospital = models.CharField(max_length=200, blank=True)

    is_primary = models.BooleanField(default=False)

    # Home address of the patient, filled in the patient form.
    address = models.ForeignKey(
        "customers.CustomerAddress",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="patients"
    )

    is_active = models.BooleanField(default=True)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "patients"
        ordering = ["-created_at"]

    @property
    def current_age(self):
        """Age in years: from date_of_birth when known, else the typed age."""
        if self.date_of_birth:
            from datetime import date
            today = date.today()
            dob = self.date_of_birth
            return today.year - dob.year - ((today.month, today.day) < (dob.month, dob.day))
        return self.age

    def __str__(self):
        return self.patient_name