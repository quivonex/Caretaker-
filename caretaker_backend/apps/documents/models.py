from django.db import models
from django.conf import settings


class Document(models.Model):

    DOCUMENT_TYPES = [
        ("AADHAAR", "Aadhaar Card"),
        ("PAN", "PAN Card"),
        ("ADDRESS_PROOF", "Address Proof"),
        ("MEDICAL_REPORT", "Medical Report"),
        ("CERTIFICATE", "Certificate"),
        ("POLICE_VERIFICATION", "Police Verification"),
        ("OTHER", "Other"),
    ]

    STATUS_CHOICES = [
        ("PENDING", "Pending"),
        ("APPROVED", "Approved"),
        ("REJECTED", "Rejected"),
    ]

    uploaded_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.PROTECT,
        related_name="uploaded_documents"
    )

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.PROTECT,
        related_name="documents"
    )

    document_type = models.CharField(
        max_length=30,
        choices=DOCUMENT_TYPES
    )

    title = models.CharField(max_length=200)

    document_file = models.FileField(
        upload_to="documents/%Y/%m/"
    )

    description = models.TextField(blank=True, null=True)

    status = models.CharField(
        max_length=20,
        choices=STATUS_CHOICES,
        default="PENDING"
    )

    admin_remarks = models.TextField(blank=True, null=True)

    verified_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="verified_documents"
    )

    verified_at = models.DateTimeField(null=True, blank=True)

    is_active = models.BooleanField(default=True)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "documents"
        ordering = ["-created_at"]

    def __str__(self):
        return f"{self.title} - {self.user.email}"

    def save(self, *args, **kwargs):
        file_obj = self.document_file
        if file_obj and getattr(file_obj, "file", None):
            name = str(file_obj.name or "").lower()
            if name.endswith((".jpg", ".jpeg", ".png", ".webp")):
                from apps.common.uploads import strip_image_metadata
                strip_image_metadata(file_obj.file)
        super().save(*args, **kwargs)