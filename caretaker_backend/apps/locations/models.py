
from django.db import models
from django.conf import settings


class LocationState(models.Model):
    name = models.CharField(max_length=100, unique=True)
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
    taluka = models.ForeignKey(
        Taluka,
        on_delete=models.PROTECT,
        related_name="villages"
    )
    name = models.CharField(max_length=100)
    pincode = models.CharField(max_length=6, blank=True)
    is_active = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "location_villages"
        ordering = ["name"]
        constraints = [
            models.UniqueConstraint(
                fields=["taluka", "name"],
                name="unique_village_per_taluka"
            )
        ]

    def __str__(self):
        return self.name
