from rest_framework import serializers
from .models import SubscriptionPlan, CustomerSubscription


class SubscriptionPlanSerializer(serializers.ModelSerializer):

    class Meta:
        model = SubscriptionPlan
        fields = [
            "id",
            "name",
            "description",
            "duration_type",
            "duration_days",
            "price",
            "features",
            "is_active",
            "created_at",
            "updated_at",
        ]

        read_only_fields = ["id", "created_at", "updated_at"]

    def validate_price(self, value):
        if value < 0:
            raise serializers.ValidationError(
                "Price cannot be negative."
            )
        return value

    def validate_duration_days(self, value):
        if value <= 0:
            raise serializers.ValidationError(
                "Duration must be greater than zero."
            )
        return value


class CustomerSubscriptionSerializer(serializers.ModelSerializer):

    customer_email = serializers.EmailField(
        source="customer.email",
        read_only=True
    )

    plan_name = serializers.CharField(
        source="plan.name",
        read_only=True
    )

    plan_price = serializers.DecimalField(
        source="plan.price",
        max_digits=10,
        decimal_places=2,
        read_only=True
    )

    def to_representation(self, instance):
        data = super().to_representation(instance)
        data["status"] = instance.effective_status
        return data

    class Meta:
        model = CustomerSubscription

        fields = [
            "id",
            "customer",
            "customer_email",
            "plan",
            "price",
            "plan_name",
            "plan_price",
            "start_date",
            "end_date",
            "status",
            "auto_renew",
            "payment_reference",
            "notes",
            "created_at",
            "updated_at",
        ]

        read_only_fields = [
            "id",
            "customer",
            "end_date",
            "status",
            "created_at",
            "updated_at",
            "price",
        ]