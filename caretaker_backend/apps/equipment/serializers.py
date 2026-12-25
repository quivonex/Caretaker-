from rest_framework import serializers
from django.utils import timezone

from .models import EquipmentItem, EquipmentRequest


class EquipmentItemSerializer(serializers.ModelSerializer):
    owner_name = serializers.SerializerMethodField()
    mode_label = serializers.CharField(source="get_mode_display", read_only=True)
    rent_basis_label = serializers.CharField(source="get_rent_basis_display", read_only=True)
    in_stock = serializers.SerializerMethodField()

    class Meta:
        model = EquipmentItem
        fields = [
            "id", "owner", "owner_name", "name", "description", "image",
            "mode", "mode_label", "sell_price", "rent_basis", "rent_basis_label",
            "rent_price", "deposit", "stock", "in_stock", "is_active",
            "created_at", "updated_at",
        ]
        read_only_fields = ["id", "owner", "created_at", "updated_at"]

    def get_owner_name(self, obj):
        center = getattr(obj.owner, "care_center", None)
        if center is not None and center.has_center and center.name:
            return center.name
        return obj.owner.get_full_name() or obj.owner.email

    def get_in_stock(self, obj):
        return obj.stock > 0

    def validate(self, attrs):
        mode = attrs.get("mode", getattr(self.instance, "mode", "RENT"))
        sell = attrs.get("sell_price", getattr(self.instance, "sell_price", None))
        rent = attrs.get("rent_price", getattr(self.instance, "rent_price", None))
        if mode in ("SELL", "BOTH") and sell is None:
            raise serializers.ValidationError({"sell_price": "Enter the sale price."})
        if mode in ("RENT", "BOTH") and rent is None:
            raise serializers.ValidationError({"rent_price": "Enter the rent."})
        for f in ("sell_price", "rent_price", "deposit"):
            if attrs.get(f) is not None and attrs[f] < 0:
                raise serializers.ValidationError({f: "Cannot be negative."})
        return attrs


class EquipmentRequestSerializer(serializers.ModelSerializer):
    customer_email = serializers.EmailField(source="customer.email", read_only=True)
    customer_name = serializers.SerializerMethodField()
    patient_name = serializers.CharField(
        source="patient.patient_name", read_only=True, allow_null=True
    )
    address_details = serializers.SerializerMethodField()
    handled_by_email = serializers.EmailField(
        source="handled_by.email", read_only=True, allow_null=True
    )
    item_name = serializers.CharField(source="item.name", read_only=True, default=None)
    item_image = serializers.ImageField(source="item.image", read_only=True, default=None)
    seller_id = serializers.IntegerField(source="item.owner_id", read_only=True, default=None)
    status_label = serializers.CharField(source="get_status_display", read_only=True)
    request_type_label = serializers.CharField(
        source="get_request_type_display", read_only=True)
    amount = serializers.SerializerMethodField()
    payment_status = serializers.SerializerMethodField()
    payment = serializers.SerializerMethodField()

    def get_amount(self, obj):
        from apps.payments.targets import equipment_amount
        value = equipment_amount(obj)
        return str(value) if value is not None else None

    def _payment(self, obj):
        from apps.payments.status import payment_info
        from apps.payments.targets import equipment_amount
        return payment_info(obj.payments.all(), equipment_amount(obj))

    def get_payment(self, obj):
        return self._payment(obj)

    def get_payment_status(self, obj):
        return self._payment(obj)["payment_status"]

    class Meta:
        model = EquipmentRequest
        fields = [
            "id", "request_number",
            "customer", "customer_email", "customer_name",
            "patient", "patient_name",
            "address", "address_details",
            "item", "item_name", "item_image", "seller_id",
            "equipment_name", "quantity", "request_type", "request_type_label",
            "rent_basis", "unit_price", "total_amount", "amount",
            "payment_status", "payment", "status_label",
            "required_from", "duration_days", "notes",
            "status", "quoted_amount", "admin_notes",
            "handled_by", "handled_by_email",
            "created_at", "updated_at",
        ]
        extra_kwargs = {"address": {"required": False},
                        "equipment_name": {"required": False}}
        read_only_fields = [
            "id", "request_number", "customer", "status", "quoted_amount",
            "rent_basis", "unit_price", "total_amount",
            "admin_notes", "handled_by", "created_at", "updated_at",
        ]

    def get_customer_name(self, obj):
        return obj.customer.get_full_name() or obj.customer.email

    def get_address_details(self, obj):
        a = obj.address
        return ", ".join(
            x for x in [a.address_line_1, a.address_line_2, a.city, a.pincode] if x
        )

    def validate(self, attrs):
        request = self.context.get("request")
        patient = attrs.get("patient", getattr(self.instance, "patient", None))
        address = attrs.get("address", getattr(self.instance, "address", None))
        if address is None and patient is not None and patient.address_id:
            address = patient.address
            attrs["address"] = address
        if address is None and request and request.user.role == "CUSTOMER":
            from apps.customers.models import CustomerAddress
            address = (CustomerAddress.objects.filter(customer=request.user)
                       .order_by("-is_default", "-created_at").first())
            attrs["address"] = address
        if address is None:
            raise serializers.ValidationError(
                {"address": "Add a patient with an address first."})
        if request and request.user.role == "CUSTOMER":
            if patient and patient.customer_id != request.user.id:
                raise serializers.ValidationError(
                    {"patient": "You can select only your own patient."}
                )
            if address and address.customer_id != request.user.id:
                raise serializers.ValidationError(
                    {"address": "You can select only your own address."}
                )
        if attrs.get("quantity") is not None and attrs["quantity"] < 1:
            raise serializers.ValidationError({"quantity": "Must be at least 1."})

        item = attrs.get("item", getattr(self.instance, "item", None))
        if item is not None:
            if not item.is_active:
                raise serializers.ValidationError({"item": "This instrument is not available."})
            if not item.owner.is_active:
                raise serializers.ValidationError(
                    {"item": "This instrument's owner is not active."})
            kind = attrs.get("request_type", getattr(self.instance, "request_type", "RENT"))
            if kind == "PURCHASE" and not item.can_sell:
                raise serializers.ValidationError({"request_type": "This instrument is only for rent."})
            if kind == "RENT" and not item.can_rent:
                raise serializers.ValidationError({"request_type": "This instrument is only for sale."})
            qty = attrs.get("quantity", getattr(self.instance, "quantity", 1))
            if qty > item.stock:
                raise serializers.ValidationError(
                    {"quantity": f"Only {item.stock} available."})
            days = attrs.get("duration_days", getattr(self.instance, "duration_days", 1))
            unit, total = item.price_for(kind, qty, days)
            attrs["equipment_name"] = item.name
            attrs["unit_price"] = unit
            attrs["total_amount"] = total
            attrs["rent_basis"] = item.rent_basis if kind == "RENT" else ""
        elif not (attrs.get("equipment_name") or getattr(self.instance, "equipment_name", "")):
            raise serializers.ValidationError(
                {"item": "Pick an instrument from the list."})
        required_from = attrs.get(
            "required_from", getattr(self.instance, "required_from", None))
        if required_from and required_from < timezone.localdate():
            raise serializers.ValidationError(
                {"required_from": "Required date cannot be before today."})
        duration_days = attrs.get(
            "duration_days", getattr(self.instance, "duration_days", 1))
        if duration_days < 1:
            raise serializers.ValidationError(
                {"duration_days": "Duration must be at least 1 day."})
        return attrs
