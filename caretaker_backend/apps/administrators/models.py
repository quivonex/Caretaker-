
from django.db import models
from django.conf import settings


class AdministratorProfile(models.Model):

    user = models.OneToOneField(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="administrator_profile"
    )

    employee_code = models.CharField(
        max_length=50,
        unique=True
    )

    designation = models.CharField(
        max_length=100,
        default="Caretaker Admin"
    )

    joining_date = models.DateField(
        null=True,
        blank=True
    )

    # Filled by the caretaker admin from the mobile app.
    profile_photo = models.ImageField(
        upload_to="administrators/profile/", null=True, blank=True)
    address = models.TextField(blank=True)
    city = models.CharField(max_length=100, blank=True)
    pincode = models.CharField(max_length=6, blank=True)
    bank_account_holder = models.CharField(max_length=150, blank=True)
    bank_name = models.CharField(max_length=150, blank=True)
    bank_account_number = models.CharField(max_length=30, blank=True)
    bank_ifsc = models.CharField(max_length=11, blank=True)
    upi_id = models.CharField(max_length=100, blank=True)

    is_active = models.BooleanField(default=True)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "administrator_profiles"
        ordering = ["-created_at"]

    def __str__(self):
        return f"{self.user.email} - {self.employee_code}"


class AdminRegionAssignment(models.Model):

    administrator = models.ForeignKey(
        AdministratorProfile,
        on_delete=models.CASCADE,
        related_name="region_assignments"
    )

    state = models.ForeignKey(
        "locations.LocationState",
        on_delete=models.PROTECT,
        related_name="admin_assignments"
    )

    district = models.ForeignKey(
        "locations.District",
        on_delete=models.PROTECT,
        null=True,
        blank=True,
        related_name="admin_assignments"
    )

    taluka = models.ForeignKey(
        "locations.Taluka",
        on_delete=models.PROTECT,
        null=True,
        blank=True,
        related_name="admin_assignments"
    )

    village = models.ForeignKey(
        "locations.Village",
        on_delete=models.PROTECT,
        null=True,
        blank=True,
        related_name="admin_assignments"
    )

    assigned_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="assigned_admin_regions"
    )

    is_active = models.BooleanField(default=True)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "admin_region_assignments"
        ordering = ["-created_at"]

    def __str__(self):
        return f"{self.administrator.user.email} - {self.state.name}"
