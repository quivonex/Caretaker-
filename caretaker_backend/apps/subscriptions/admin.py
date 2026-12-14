from django.contrib import admin
from .models import SubscriptionPlan, CustomerSubscription


@admin.register(SubscriptionPlan)
class SubscriptionPlanAdmin(admin.ModelAdmin):
    list_display = (
        "id",
        "name",
        "duration_type",
        "duration_days",
        "price",
        "is_active",
    )
    list_filter = ("duration_type", "is_active")
    search_fields = ("name",)


@admin.register(CustomerSubscription)
class CustomerSubscriptionAdmin(admin.ModelAdmin):
    list_display = (
        "id",
        "customer",
        "plan",
        "start_date",
        "end_date",
        "status",
        "auto_renew",
    )
    list_filter = ("status", "auto_renew", "start_date")
    search_fields = ("customer__email", "plan__name")