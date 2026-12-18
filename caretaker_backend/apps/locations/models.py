from django.conf import settings
from django.db import models


# ==========================================================
# Location master: State > District > Taluka > Village
# Filled from data/location_pincodes.csv (India Post directory)
# by `python manage.py import_locations`. Admins can still add
# rows by hand; those have no external_id.
# ==========================================================

class LocationState(models.Model):
    # state_id from the CSV. Empty for states entered by hand.
    external_id = models.PositiveIntegerField(unique=True, null=True, blank=True)
    name = models.CharField(max_length=100, unique=True)
    # Standard 2-letter code (MH, DL, KA...). The CSV has none, so the
    # import fills it from a fixed list.
    code = models.CharField(max_length=10, unique=True)
    country = models.CharField(max_length=100, default="India")
    is_active = models.BooleanField(default=True)
    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True
    )
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "location_states"
        ordering = ["name"]

    def __str__(self):
        return self.name


class District(models.Model):
    external_id = models.PositiveIntegerField(unique=True, null=True, blank=True)
    state = models.ForeignKey(
        LocationState,
        on_delete=models.PROTECT,
        related_name="districts"
    )
    name = models.CharField(max_length=100)
    is_active = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "location_districts"
        ordering = ["name"]
        constraints = [
            models.UniqueConstraint(
                fields=["state", "name"],
                name="unique_district_per_state"
            )
        ]

    def __str__(self):
        return self.name


class Taluka(models.Model):
    external_id = models.PositiveIntegerField(unique=True, null=True, blank=True)
    district = models.ForeignKey(
        District,
        on_delete=models.PROTECT,
        related_name="talukas"
    )
    name = models.CharField(max_length=100)
    is_active = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "location_talukas"
        ordering = ["name"]
        constraints = [
            models.UniqueConstraint(
                fields=["district", "name"],
                name="unique_taluka_per_district"
            )
        ]

    def __str__(self):
        return self.name


class Village(models.Model):
    """A village / locality with its post office details.
    One row per row of data/location_pincodes.csv (India Post directory).

    Every village belongs to a district. The taluka is empty when the
    CSV row has no taluka (4,848 rows): such a village sits directly
    under its district."""

    class OfficeType(models.TextChoices):
        HEAD_OFFICE = "HO", "Head office"
        SUB_OFFICE = "PO", "Sub office"
        BRANCH_OFFICE = "BO", "Branch office"

    # id from the CSV, so the import can run again without duplicates.
    # Empty for villages entered by hand.
    external_id = models.PositiveIntegerField(unique=True, null=True, blank=True)

    district = models.ForeignKey(
        District,
        on_delete=models.PROTECT,
        related_name="villages"
    )
    taluka = models.ForeignKey(
        Taluka,
        on_delete=models.PROTECT,
        related_name="villages",
        null=True,
        blank=True
    )

    name = models.CharField(max_length=100)          # CSV locality
    pincode = models.CharField(max_length=6, blank=True, db_index=True)

    # Post office details
    office_name = models.CharField(max_length=100, blank=True)
    office_type = models.CharField(
        max_length=2, choices=OfficeType.choices, blank=True
    )
    is_delivery = models.BooleanField(default=True)
    head_office = models.CharField(max_length=100, blank=True)
    division = models.CharField(max_length=100, blank=True)
    region = models.CharField(max_length=100, blank=True)
    circle = models.CharField(max_length=100, blank=True)

    # Empty for the 13,820 CSV rows without coordinates
    latitude = models.DecimalField(
        max_digits=9, decimal_places=6, null=True, blank=True
    )
    longitude = models.DecimalField(
        max_digits=9, decimal_places=6, null=True, blank=True
    )

    is_active = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "location_villages"
        ordering = ["name", "pincode"]
        # The same locality name can have several post offices (and so
        # several rows) in one taluka, so names are not unique. The
        # create API checks taluka + name + pincode for hand entries.
        indexes = [
            models.Index(fields=["taluka", "name"]),
            models.Index(fields=["district", "name"]),
        ]

    def clean(self):
        from django.core.exceptions import ValidationError
        if self.taluka_id and self.taluka.district_id != self.district_id:
            raise ValidationError(
                {"taluka": "Taluka does not belong to the district."}
            )

    def __str__(self):
        return f"{self.name} ({self.pincode})" if self.pincode else self.name
