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

    date_of_birth = models.DateField()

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

    def __str__(self):
        return self.patient_name