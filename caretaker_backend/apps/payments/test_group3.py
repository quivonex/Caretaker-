from datetime import date, timedelta
from decimal import Decimal
from io import StringIO

from django.core.management import call_command
from django.db import IntegrityError, transaction
from django.test import TestCase
from django.utils import timezone
from rest_framework.test import APIClient

from apps.accounts.models import User
from apps.care_requests.models import CareRequest
from apps.caretakers.models import CaretakerPayout
from apps.customers.models import CustomerAddress
from apps.equipment.models import EquipmentItem, EquipmentRequest
from apps.invoices.models import Invoice
from apps.payments.commission import mark_commissions_paid
from apps.payments.models import Commission, CommissionOrder, Payment
from apps.payments.targets import care_request_amount
from apps.subscriptions.models import CustomerSubscription, SubscriptionPlan
from apps.subscriptions.serializers import CustomerSubscriptionSerializer


class Group3Tests(TestCase):
    @classmethod
    def setUpTestData(cls):
        call_command("seed_dummy_data", stdout=StringIO())

    def client_for(self, email):
        client = APIClient()
        client.force_authenticate(User.objects.get(email=email))
        return client

    def test_agreed_amount_is_frozen_and_recalculated_when_days_change(self):
        cr = CareRequest.objects.filter(
            customer__email="customer1@example.com").first()
        cr.care_location = "HOME"
        cr.care_center = None
        cr.save(update_fields=["care_location", "care_center", "updated_at"])
        old = cr.agreed_amount
        cr.service.price = Decimal("9999")
        cr.service.save(update_fields=["price"])
        cr.refresh_from_db()
        self.assertEqual(care_request_amount(cr), old)
        cr.duration_days += 1
        cr.save(update_fields=["duration_days"])
        self.assertEqual(care_request_amount(cr),
                         cr.service.price * Decimal(cr.duration_days))

    def test_upi_utr_is_unique_case_insensitively(self):
        cr = CareRequest.objects.filter(
            customer__email="customer1@example.com").first()
        cr = CareRequest.objects.create(
            customer=cr.customer, patient=cr.patient, service=cr.service,
            address=cr.address, preferred_date=date.today() + timedelta(days=30),
            duration_days=1, status="APPROVED",
            handled_by=User.objects.get(email="cadmin1@example.com"))
        client = self.client_for("customer1@example.com")
        payload = {"care_request": cr.id, "amount": "1", "utr_number": "UTR12345678"}
        response = client.post("/api/payments/upi/submit/", payload)
        self.assertEqual(response.status_code, 201, response.content)
        response = client.post("/api/payments/upi/submit/", {
            **payload, "utr_number": "utr12345678"})
        self.assertEqual(response.status_code, 400)

    def test_refund_complete_cancels_invoice_and_waves_due_commission(self):
        cr = CareRequest.objects.filter(
            customer__email="customer1@example.com").first()
        admin = User.objects.get(email="cadmin1@example.com")
        payment = Payment.objects.create(
            customer=cr.customer, care_request=cr, amount=Decimal("10"),
            status="REFUND_PENDING", paid_to=admin)
        Invoice.objects.create(
            payment=payment, customer=cr.customer, subtotal=Decimal("10"),
            total_amount=Decimal("10"), status="GENERATED")
        Commission.objects.create(
            payer=admin, source="CARE", payment=payment, care_request=cr,
            base_amount=Decimal("10"), percent=Decimal("2"),
            amount=Decimal("0.20"), status="DUE")
        response = self.client_for("cadmin1@example.com").post(
            "/api/payments/refund-complete/",
            {"payment_id": payment.id, "refund_reference": "REF-123"})
        self.assertEqual(response.status_code, 200)
        payment.refresh_from_db()
        self.assertEqual(payment.status, "REFUNDED")
        self.assertEqual(payment.refund_reference, "REF-123")
        self.assertEqual(payment.invoice.status, "CANCELLED")
        self.assertEqual(payment.commission.status, "WAIVED")

    def test_commission_order_remembers_first_order(self):
        cr = CareRequest.objects.filter(
            customer__email="customer1@example.com").first()
        admin = User.objects.get(email="cadmin1@example.com")
        payment = Payment.objects.create(
            customer=cr.customer, care_request=cr, amount=Decimal("10"),
            status="PENDING", paid_to=admin)
        commission = Commission.objects.create(
            payer=admin, source="CARE", payment=payment, care_request=cr,
            base_amount=Decimal("10"), percent=Decimal("2"),
            amount=Decimal("0.20"), status="DUE")
        order = CommissionOrder.objects.create(
            order_id="order_first", payer=admin, amount=Decimal("0.20"),
            commission_ids=[commission.id])
        self.assertEqual(mark_commissions_paid(order.order_id, "pay_1"), 1)
        commission.refresh_from_db()
        self.assertEqual(commission.status, "PAID")
        mark_commissions_paid(order.order_id, "pay_2")
        order.refresh_from_db()
        self.assertTrue(order.already_paid)

    def test_subscription_expiry_and_30_day_end(self):
        customer = User.objects.create_user(
            email="subcustomer@example.com", password="x",
            role="CUSTOMER")
        plan = SubscriptionPlan.objects.create(
            name="Thirty", duration_days=30, price=Decimal("100"))
        client = APIClient()
        client.force_authenticate(customer)
        response = client.post("/api/subscriptions/subscribe/", {"plan": plan.id})
        self.assertEqual(response.status_code, 201)
        sub = CustomerSubscription.objects.get(customer=customer)
        self.assertEqual(sub.end_date, sub.start_date + timedelta(days=29))
        sub.status = "ACTIVE"
        sub.end_date = date.today() - timedelta(days=1)
        sub.save(update_fields=["status", "end_date", "updated_at"])
        self.assertEqual(CustomerSubscriptionSerializer(sub).data["status"],
                         "EXPIRED")
        call_command("expire_subscriptions")
        sub.refresh_from_db()
        self.assertEqual(sub.status, "EXPIRED")

    def test_equipment_stock_changes_and_inactive_owner_is_refused(self):
        customer = User.objects.create_user(
            email="equipmentcustomer@example.com", password="x",
            role="CUSTOMER")
        admin = User.objects.create_user(
            email="equipmentadmin@example.com", password="x",
            role="CARETAKER_ADMIN")
        address = CustomerAddress.objects.create(
            customer=customer, full_name="Customer", phone="9876543210",
            address_line_1="A", city="Pune", state="Maharashtra",
            pincode="411001")
        item = EquipmentItem.objects.create(
            owner=admin, name="Wheelchair", mode="RENT",
            rent_price=Decimal("100"), stock=2)
        request = EquipmentRequest.objects.create(
            customer=customer, address=address, item=item,
            equipment_name=item.name, quantity=1, request_type="RENT",
            required_from=date.today(), duration_days=1)
        client = APIClient()
        client.force_authenticate(admin)
        response = client.post("/api/equipment/update-status/", {
            "equipment_request_id": request.id, "status": "APPROVED"})
        self.assertEqual(response.status_code, 200)
        item.refresh_from_db()
        self.assertEqual(item.stock, 1)
        response = client.post("/api/equipment/update-status/", {
            "equipment_request_id": request.id, "status": "CANCELLED"})
        self.assertEqual(response.status_code, 200)
        item.refresh_from_db()
        self.assertEqual(item.stock, 2)

        admin.is_active = False
        admin.save(update_fields=["is_active"])
        from apps.payments.targets import PaymentTargetError, resolve_target
        request.status = "APPROVED"
        request.save(update_fields=["status", "updated_at"])
        with self.assertRaises(PaymentTargetError):
            resolve_target(customer, {"equipment_request_id": request.id})

    def test_payout_database_and_request_rules(self):
        caretaker = User.objects.get(email="caretaker1@example.com")
        with self.assertRaises(IntegrityError):
            with transaction.atomic():
                CaretakerPayout.objects.create(
                    caretaker=caretaker, amount=Decimal("0"))
        payout = CaretakerPayout.objects.create(
            caretaker=caretaker, amount=Decimal("10"), status="PENDING",
            requested_at=timezone.now())
        response = self.client_for("caretaker1@example.com").post(
            "/api/caretakers/payouts/request/",
            {"payout_ids": [payout.id]})
        self.assertEqual(response.status_code, 400)
        self.assertEqual(response.json()["message"],
                         "You have already requested this payment.")

    def test_super_admin_can_move_request_from_inactive_admin(self):
        inactive = User.objects.create_user(
            email="inactiveadmin@example.com", password="x",
            role="CARETAKER_ADMIN", is_active=False)
        active = User.objects.create_user(
            email="activeadmin@example.com", password="x",
            role="CARETAKER_ADMIN", is_active=True)
        cr = CareRequest.objects.filter(
            customer__email="customer1@example.com").first()
        cr.handled_by = inactive
        cr.status = "APPROVED"
        cr.save(update_fields=["handled_by", "status", "updated_at"])
        response = self.client_for("superadmin@example.com").post(
            "/api/care-requests/change-admin/",
            {"request_id": cr.id, "admin_id": active.id})
        self.assertEqual(response.status_code, 200)
        cr.refresh_from_db()
        self.assertEqual(cr.handled_by_id, active.id)
