from django.db import models
from django.conf import settings
from django.utils import timezone
from datetime import timedelta


class SubscriptionPlan(models.Model):

    DURATION_CHOICES = [
        ("MONTHLY", "Monthly"),
        ("QUARTERLY", "Quarterly"),
        ("HALF_YEARLY", "Half Yearly"),
        ("YEARLY", "Yearly"),
    ]

    name = models.CharField(max_length=150, unique=True)
    description = models.TextField(blank=True, null=True)

    duration_type = models.CharField(
        max_length=20,
        choices=DURATION_CHOICES,
        default="MONTHLY"
    )

    duration_days = models.PositiveIntegerField(default=30)
    price = models.DecimalField(max_digits=10, decimal_places=2)

    features = models.JSONField(default=list, blank=True)

    is_active = models.BooleanField(default=True)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "subscription_plans"
        ordering = ["price"]

    def __str__(self):
        return self.name


class CustomerSubscription(models.Model):

    STATUS_CHOICES = [
        ("PENDING", "Pending"),
        ("ACTIVE", "Active"),
        ("EXPIRED", "Expired"),
        ("CANCELLED", "Cancelled"),
    ]

    customer = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="subscriptions",
        limit_choices_to={"role": "CUSTOMER"}
    )

    plan = models.ForeignKey(
        SubscriptionPlan,
        on_delete=models.PROTECT,
        related_name="customer_subscriptions"
    )

    price = models.DecimalField(
        max_digits=10, decimal_places=2, null=True, blank=True)

    start_date = models.DateField(default=timezone.localdate)
    end_date = models.DateField()

    status = models.CharField(
        max_length=20,
        choices=STATUS_CHOICES,
        default="PENDING"
    )

    auto_renew = models.BooleanField(default=False)

    payment_reference = models.CharField(
        max_length=150,
        blank=True,
        null=True
    )

    notes = models.TextField(blank=True, null=True)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "customer_subscriptions"
        ordering = ["-created_at"]

    def save(self, *args, **kwargs):
        old_plan_id = None
        if not self._state.adding and self.pk:
            old_plan_id = type(self).objects.filter(pk=self.pk).values_list(
                "plan_id", flat=True).first()
        recalculate_price = self._state.adding or self.plan_id != old_plan_id
        if recalculate_price:
            self.price = self.plan.price
            update_fields = kwargs.get("update_fields")
            if update_fields is not None:
                kwargs["update_fields"] = set(update_fields) | {"price"}
        if not self.end_date and self.plan_id:
            self.end_date = self.start_date + timedelta(
                days=self.plan.duration_days - 1
            )
        super().save(*args, **kwargs)

    def __str__(self):
        return f"{self.customer.email} - {self.plan.name}"

    @property
    def effective_status(self):
        if self.status == "ACTIVE" and self.end_date < timezone.localdate():
            return "EXPIRED"
        return self.status