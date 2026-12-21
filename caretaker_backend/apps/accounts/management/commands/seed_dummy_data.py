"""Fill the database with dummy users and linked records for testing.

    python manage.py seed_dummy_data            # create
    python manage.py seed_dummy_data --reset    # delete the dummy data, then create again
    python manage.py seed_dummy_data --delete   # only delete the dummy data

Creates 5 users for each role (caretaker admin, caretaker, customer)
plus 1 super admin. Every password is Dummy@123. Log in with the e-mail.

Caretaker admin N registers caretaker N; caretaker N works for customer N
in the same district. Each customer gets an address, 2 patients and
3 care requests:
  1. COMPLETED  - assignment completed, 2 days attendance, payment +
                  invoice, rating, caretaker payout
  2. IN_PROGRESS - assignment accepted, checked in today
  3. PENDING    - waiting for an admin
Customers 1-2 also have an active subscription, customers 1 and 3 a
complaint. Notifications are created by the app's own signals.

Caretaker admins 1-2 run a care center (facilities, daily / monthly
rate, UPI QR id); admins 3-5 only have UPI details. Every admin lists
3 instruments (rent / sale / both). Customers 1-2 also have a care
center booking paid by UPI (commission due for customer 1, paid for
customer 2); customer 1 bought an instrument (commission due) and
customer 3 asked to rent one (approved, not paid yet).

Only the users listed in this file (and what belongs to them) are
touched; real data is left alone. Uses the imported locations
(python manage.py import_locations) when they exist.
"""
from datetime import date, datetime, time, timedelta
from decimal import Decimal

from django.core.management.base import BaseCommand, CommandError
from django.db import transaction
from django.utils import timezone

from apps.accounts.models import User

PASSWORD = "Dummy@123"
DOMAIN = "example.com"

SUPER_ADMIN = ("superadmin", "Super", "Admin")

# (email name, first name, last name, district, gender)
CARETAKER_ADMINS = [
    ("cadmin1", "Rahul", "Deshmukh", "Pune", "MALE"),
    ("cadmin2", "Sneha", "Kulkarni", "Mumbai", "FEMALE"),
    ("cadmin3", "Amit", "Patil", "Nashik", "MALE"),
    ("cadmin4", "Pooja", "Joshi", "Nagpur", "FEMALE"),
    ("cadmin5", "Vikas", "Shinde", "Satara", "MALE"),
]
CARETAKERS = [
    ("caretaker1", "Sunita", "Pawar", "Pune", "FEMALE"),
    ("caretaker2", "Ganesh", "More", "Mumbai", "MALE"),
    ("caretaker3", "Kavita", "Jadhav", "Nashik", "FEMALE"),
    ("caretaker4", "Sachin", "Gaikwad", "Nagpur", "MALE"),
    ("caretaker5", "Anita", "Chavan", "Satara", "FEMALE"),
]
CUSTOMERS = [
    ("customer1", "Prakash", "Bhosale", "Pune", "MALE"),
    ("customer2", "Meena", "Sawant", "Mumbai", "FEMALE"),
    ("customer3", "Suresh", "Kale", "Nashik", "MALE"),
    ("customer4", "Asha", "Naik", "Nagpur", "FEMALE"),
    ("customer5", "Dilip", "Mane", "Satara", "MALE"),
]

CATEGORIES = {
    "Elderly Care": [
        ("Elderly Day Care", "Daytime help for senior citizens: food, medicine, walking.", "1200", 480),
        ("24 Hour Elderly Care", "Round-the-clock live-in caretaker for senior citizens.", "2500", 1440),
    ],
    "Nursing Care": [
        ("Post Surgery Care", "Wound dressing, medicine and recovery support after surgery.", "1800", 480),
        ("Injection & IV Support", "Trained caretaker for injections, IV drip and vitals.", "800", 120),
    ],
    "Patient Care": [
        ("Bedridden Patient Care", "Hygiene, feeding and turning for bedridden patients.", "1500", 720),
        ("Physiotherapy Assistance", "Help with daily exercises given by the physiotherapist.", "900", 90),
    ],
}

PLANS = [
    ("Monthly Care Plan", "MONTHLY", 30, "2999",
     ["2 home visits per week", "Phone support", "Priority booking"]),
    ("Quarterly Care Plan", "QUARTERLY", 90, "7999",
     ["3 home visits per week", "Phone support", "Priority booking", "Monthly health report"]),
]

# (name, description, mode, sell price, rent basis, rent price, deposit, stock)
EQUIPMENT_ITEMS = [
    ("Wheelchair", "Foldable steel wheelchair", "RENT", None, "DAILY", "150", "1000", 4),
    ("Oxygen Concentrator", "5 litre oxygen concentrator", "BOTH", "38000", "MONTHLY", "4500", "5000", 2),
    ("Walker", "Adjustable aluminium walker", "SELL", "1800", "DAILY", None, "0", 6),
]

CENTER_FACILITIES = [
    "24 hour nursing", "AC room",
    {"name": "Physiotherapy", "rate": "300", "unit": "DAY"},
    {"name": "Doctor visit", "rate": "500", "unit": "ONE_TIME"},
    "Veg food 3 times a day",
]

PATIENTS = [
    # (name pattern, relationship, years old, gender, condition, blood group)
    ("{last} Aaji", "GRANDMOTHER", 78, "FEMALE", "Diabetes, knee pain", "B+"),
    ("{last} Baba", "FATHER", 70, "MALE", "High blood pressure, recovering from hip surgery", "O+"),
]


def email(handle):
    return f"{handle}@{DOMAIN}"


def all_emails():
    handles = [SUPER_ADMIN[0]] + [r[0] for r in CARETAKER_ADMINS + CARETAKERS + CUSTOMERS]
    return [email(h) for h in handles]


class Command(BaseCommand):
    help = "Create 5 dummy users per role with linked data (password Dummy@123)."

    def add_arguments(self, parser):
        parser.add_argument("--reset", action="store_true",
                            help="Delete the dummy data first, then create it again.")
        parser.add_argument("--delete", action="store_true",
                            help="Only delete the dummy data.")

    def handle(self, *args, **opts):
        existing = User.objects.filter(email__in=all_emails())
        if opts["delete"] or opts["reset"]:
            with transaction.atomic():
                self.delete_dummy_data()
            self.stdout.write(self.style.WARNING("Dummy data deleted."))
            if opts["delete"]:
                return
        elif existing.exists():
            raise CommandError(
                "Dummy users already exist. Use --reset to create them again "
                "or --delete to remove them.")

        with transaction.atomic():
            self.today = timezone.localdate()
            self.services = self.seed_services()
            self.plans = self.seed_plans()
            superadmin = self.make_user(SUPER_ADMIN[0], SUPER_ADMIN[1], SUPER_ADMIN[2],
                                        "SUPER_ADMIN", 0, is_staff=True, is_superuser=True)
            for i in range(5):
                admin = self.seed_caretaker_admin(i, superadmin)
                caretaker = self.seed_caretaker(i, admin)
                self.seed_customer(i, admin, caretaker)

        self.print_logins()

    # ------------------------------------------------------------------
    def make_user(self, handle, first, last, role, n, **extra):
        user = User(email=email(handle), first_name=first, last_name=last,
                    role=role, phone=f"90000{n:05d}", is_active=True,
                    is_verified=True, **extra)
        user.set_password(PASSWORD)  # hashed like any other password
        user.save()
        return user

    def location(self, district_name):
        """State / district / taluka / village for a district name, from
        the imported data. Empty when locations are not imported."""
        from apps.locations.models import District, Village
        district = (District.objects.select_related("state")
                    .filter(name__iexact=district_name, state__name__iexact="Maharashtra")
                    .first())
        if not district:
            return {"state": None, "district": None, "taluka": None, "village": None,
                    "pincode": "411001", "state_name": "Maharashtra"}
        village = (Village.objects.filter(district=district, taluka__isnull=False,
                                          is_delivery=True)
                   .exclude(pincode="").select_related("taluka").order_by("id").first()
                   or Village.objects.filter(district=district).order_by("id").first())
        return {"state": district.state, "district": district,
                "taluka": village.taluka if village else None, "village": village,
                "pincode": (village.pincode if village else "") or "411001",
                "state_name": district.state.name}

    def seed_services(self):
        from apps.services.models import CareService, ServiceCategory
        services = []
        for cat_name, items in CATEGORIES.items():
            category, _ = ServiceCategory.objects.get_or_create(
                name=cat_name, defaults={"description": f"{cat_name} services"})
            for name, desc, price, minutes in items:
                service, _ = CareService.objects.get_or_create(
                    category=category, name=name,
                    defaults={"description": desc, "price": Decimal(price),
                              "duration_minutes": minutes})
                services.append(service)
        return services

    def seed_plans(self):
        from apps.subscriptions.models import SubscriptionPlan
        plans = []
        for name, kind, days, price, features in PLANS:
            plan, _ = SubscriptionPlan.objects.get_or_create(
                name=name, defaults={"description": f"{name} for regular home care",
                                     "duration_type": kind, "duration_days": days,
                                     "price": Decimal(price), "features": features})
            plans.append(plan)
        return plans

    # ------------------------------------------------------------------
    def seed_caretaker_admin(self, i, superadmin):
        from apps.administrators.models import AdministratorProfile, AdminRegionAssignment
        handle, first, last, district, _ = CARETAKER_ADMINS[i]
        user = self.make_user(handle, first, last, "CARETAKER_ADMIN", 100 + i + 1)
        loc = self.location(district)
        profile = AdministratorProfile.objects.create(
            user=user, employee_code=f"ADM-DEMO-{i + 1:02d}",
            designation="Caretaker Admin", joining_date=self.today - timedelta(days=365),
            address=f"Office {i + 1}, Main Road, {district}", city=district,
            pincode=loc["pincode"], bank_account_holder=f"{first} {last}",
            bank_name="State Bank of India", bank_account_number=f"3000000000{i + 1}",
            bank_ifsc="SBIN0000123", upi_id=f"{handle}@upi")
        if loc["state"]:
            AdminRegionAssignment.objects.create(
                administrator=profile, state=loc["state"], district=loc["district"],
                assigned_by=superadmin)
        self.seed_center_and_items(i, user, district, loc)
        return user

    def seed_center_and_items(self, i, admin, district, loc):
        from apps.centers.models import CareCenter
        from apps.equipment.models import EquipmentItem
        has_center = i < 2
        CareCenter.objects.create(
            owner=admin, has_center=has_center,
            name=f"{district} Care Home" if has_center else "",
            description="Safe stay with trained caretakers and nurses." if has_center else "",
            address=f"Plot {20 + i}, Hospital Road, {district}" if has_center else "",
            city=district, district=loc["district"], pincode=loc["pincode"],
            phone=f"92000{i + 1:05d}", capacity=20 if has_center else None,
            facilities=CENTER_FACILITIES if has_center else [],
            daily_rate=Decimal("1500") if has_center else None,
            monthly_rate=Decimal("40000") if has_center else None,
            upi_id=f"{CARETAKER_ADMINS[i][0]}@upi")
        for name, desc, mode, sell, basis, rent, deposit, stock in EQUIPMENT_ITEMS:
            EquipmentItem.objects.create(
                owner=admin, name=name, description=desc, mode=mode,
                sell_price=Decimal(sell) if sell else None, rent_basis=basis,
                rent_price=Decimal(rent) if rent else None, deposit=Decimal(deposit),
                stock=stock)

    def seed_caretaker(self, i, admin):
        from apps.availability.models import CaretakerAvailability
        from apps.caretakers.models import CaretakerProfile
        from apps.caretakers.serializers import next_employee_code
        handle, first, last, district, gender = CARETAKERS[i]
        user = self.make_user(handle, first, last, "CARETAKER", 200 + i + 1)
        loc = self.location(district)
        CaretakerProfile.objects.create(
            user=user, employee_code=next_employee_code(),
            date_of_birth=date(1985 + i * 2, 3 + i, 10 + i), gender=gender,
            address=f"House {10 + i}, Shivaji Nagar, {district}",
            state=loc["state"], district=loc["district"], taluka=loc["taluka"],
            village=loc["village"], pincode=loc["pincode"],
            qualification=["GNM Nursing", "ANM", "Caregiver Certificate",
                           "B.Sc Nursing", "Home Health Aide"][i],
            experience_years=3 + i, skills="Elderly care, BP and sugar check, wound dressing",
            languages="Marathi, Hindi, English",
            emergency_contact_name=f"{last} family", emergency_contact_number=f"91000{i + 1:05d}",
            joining_date=self.today - timedelta(days=200 - i * 10),
            bank_account_holder=f"{first} {last}", bank_name="Bank of Maharashtra",
            bank_account_number=f"6000000000{i + 1}", bank_ifsc="MAHB0000456",
            upi_id=f"{handle}@upi", created_by=admin, verification_status="VERIFIED",
            aadhaar_number=f"5000000000{i + 1:02d}",
            police_certificate_number=f"PCC-DEMO-{i + 1:03d}", is_addicted=False)
        for day in ["MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY"]:
            CaretakerAvailability.objects.create(
                caretaker=user, day=day, start_time=time(9, 0), end_time=time(18, 0))
        return user

    def seed_customer(self, i, admin, caretaker):
        from apps.complaints.models import Complaint
        from apps.customers.models import CustomerAddress
        from apps.patients.models import Patient
        from apps.subscriptions.models import CustomerSubscription
        handle, first, last, district, gender = CUSTOMERS[i]
        user = self.make_user(handle, first, last, "CUSTOMER", 300 + i + 1)
        loc = self.location(district)
        address = CustomerAddress.objects.create(
            customer=user, full_name=f"{first} {last}", phone=user.phone,
            address_line_1=f"Flat {101 + i}, Sai Residency",
            address_line_2="Near Ganpati Mandir",
            landmark=loc["village"].name if loc["village"] else "Main Chowk",
            city=district, state=loc["state_name"], pincode=loc["pincode"],
            address_type="HOME", is_default=True)

        patients = []
        for n, (pattern, relation, age, p_gender, condition, blood) in enumerate(PATIENTS):
            patients.append(Patient.objects.create(
                customer=user, patient_name=pattern.format(last=last),
                date_of_birth=date(self.today.year - age, 6, 15), gender=p_gender,
                relationship=relation, phone=user.phone, blood_group=blood,
                medical_condition=condition, allergies="None known",
                special_instructions="Give medicines after food.",
                doctor_name=["Dr. Apte", "Dr. Gokhale"][n],
                doctor_phone=f"93000{i * 2 + n + 1:05d}",
                doctor_hospital=f"{district} City Hospital",
                is_primary=(n == 0), address=address))

        completed = self.completed_job(i, user, admin, caretaker, patients[0], address)
        self.active_job(i, user, admin, caretaker, patients[1], address)
        self.pending_request(i, user, patients[0], address)
        if i < 2:
            self.center_booking(i, user, admin, patients[1], address)
        if i == 0:
            self.equipment_purchase(user, admin, patients[0], address)
        if i == 2:
            self.equipment_rent(user, admin, patients[1], address)

        if i < 2:
            plan = self.plans[i]
            CustomerSubscription.objects.create(
                customer=user, plan=plan, start_date=self.today - timedelta(days=10),
                end_date=self.today - timedelta(days=10) + timedelta(days=plan.duration_days),
                status="ACTIVE", payment_reference=f"DEMO-SUB-{i + 1}")
        if i in (0, 2):
            Complaint.objects.create(
                customer=user, raised_by=user, caretaker=caretaker, assignment=completed,
                category="LATE_SERVICE" if i == 0 else "SERVICE_QUALITY",
                subject="Caretaker came late" if i == 0 else "Need more care with medicines",
                description="Dummy complaint for testing the complaints screens.",
                priority="MEDIUM", status="OPEN" if i == 0 else "RESOLVED",
                assigned_to=admin,
                resolution_notes="" if i == 0 else "Spoke to caretaker, fixed.",
                resolved_at=None if i == 0 else timezone.now())

    # ------------------------------------------------------------------
    def care_request(self, i, customer, patient, address, service, status, start, days,
                     admin=None, **extra):
        from apps.care_requests.models import CareRequest
        basis = "DAILY" if days < 7 else ("WEEKLY" if days < 30 else "MONTHLY")
        values = dict(
            care_basis=basis, time_from=time(9, 0), time_to=time(18, 0),
            care_location="HOME",
            accommodation_by="CUSTOMER" if days >= 7 else "CARETAKER",
            meals_by="CUSTOMER")
        values.update(extra)
        return CareRequest.objects.create(
            customer=customer, patient=patient, service=service, address=address,
            medical_condition=patient.medical_condition,
            additional_requirements="Caretaker should speak Marathi.",
            preferred_date=start, preferred_time=time(9, 0), duration_days=days,
            status=status, handled_by=admin,
            handled_at=timezone.now() if admin else None, **values)

    def at(self, day, hour, minute=0):
        return timezone.make_aware(datetime.combine(day, time(hour, minute)))

    def completed_job(self, i, customer, admin, caretaker, patient, address):
        from apps.assignments.models import Assignment
        from apps.attendance.models import Attendance
        from apps.caretakers.models import CaretakerPayout
        from apps.payments.models import Payment
        from apps.payments.targets import care_request_amount
        from apps.ratings.models import Rating

        start = self.today - timedelta(days=10)
        cr = self.care_request(i, customer, patient, address, self.services[i % len(self.services)],
                               "COMPLETED", start, 2, admin)
        assignment = Assignment.objects.create(
            care_request=cr, caretaker=caretaker, assigned_by=admin, status="ACCEPTED",
            work_status="NOT_STARTED", responded_at=self.at(start - timedelta(days=1), 10))
        for d in range(2):
            day = start + timedelta(days=d)
            Attendance.objects.create(
                caretaker=caretaker, assignment=assignment, attendance_date=day,
                check_in=self.at(day, 9), check_out=self.at(day, 17), status="PRESENT",
                working_hours=Decimal("8.00"), check_in_location=address.city,
                check_out_location=address.city)
        # saving as COMPLETED makes the app create the caretaker payout
        assignment.status = "COMPLETED"
        assignment.work_status = "COMPLETED"
        assignment.work_notes = "Care given for 2 days. Patient is stable."
        assignment.work_updated_at = self.at(start + timedelta(days=1), 17)
        assignment.save()

        # SUCCESS payment -> the app creates the invoice
        Payment.objects.create(
            customer=customer, care_request=cr, amount=care_request_amount(cr),
            payment_method=["UPI", "CASH", "UPI", "UPI", "CASH"][i],
            status="SUCCESS", transaction_id=f"DEMO-TXN-{i + 1:04d}",
            paid_to=admin, utr_number=f"DEMOUTR{i + 1:06d}",
            verified_by=admin, verified_at=self.at(start + timedelta(days=2), 11))

        Rating.objects.create(
            assignment=assignment, customer=customer, caretaker=caretaker,
            rating=[5, 4, 5, 3, 4][i], review="Very caring and on time." if i != 3 else
            "Good work, but came late one day.", is_approved=True)

        if i % 2 == 0:  # caretakers 1, 3, 5 already paid
            CaretakerPayout.objects.filter(assignment=assignment).update(
                status="PAID", payment_method="UPI", payment_reference=f"DEMO-PAY-{i + 1}",
                paid_at=timezone.now(), paid_by=admin)
        return assignment

    def active_job(self, i, customer, admin, caretaker, patient, address):
        from apps.assignments.models import Assignment
        from apps.attendance.models import Attendance
        start = self.today - timedelta(days=1)
        cr = self.care_request(i, customer, patient, address,
                               self.services[(i + 2) % len(self.services)],
                               "IN_PROGRESS", start, 5, admin)
        assignment = Assignment.objects.create(
            care_request=cr, caretaker=caretaker, assigned_by=admin, status="ACCEPTED",
            work_status="IN_PROGRESS", work_notes="Daily care going on.",
            work_updated_at=timezone.now(), responded_at=self.at(start - timedelta(days=1), 10))
        Attendance.objects.create(
            caretaker=caretaker, assignment=assignment, attendance_date=start,
            check_in=self.at(start, 9), check_out=self.at(start, 17), status="PRESENT",
            working_hours=Decimal("8.00"), check_in_location=address.city,
            check_out_location=address.city)
        Attendance.objects.create(
            caretaker=caretaker, assignment=assignment, attendance_date=self.today,
            check_in=self.at(self.today, 9), status="PRESENT",
            check_in_location=address.city)

    def center_booking(self, i, customer, admin, patient, address):
        """Patient stays 30 days at the admin's care center, paid by UPI."""
        from apps.payments.models import Commission, Payment
        from apps.payments.targets import care_request_amount
        center = admin.care_center
        cr = self.care_request(i, customer, patient, address, self.services[1],
                               "APPROVED", self.today + timedelta(days=2), 30, admin,
                               care_location="CENTER", care_center=center,
                               accommodation_by="CARETAKER_ADMIN",
                               meals_by="CARETAKER_ADMIN")
        # SUCCESS -> the app adds the super admin's commission (DUE)
        payment = Payment.objects.create(
            customer=customer, care_request=cr, amount=care_request_amount(cr),
            payment_method="UPI", status="SUCCESS", paid_to=admin,
            utr_number=f"DEMOCTR{i + 1:06d}", transaction_id=f"DEMO-CTR-{i + 1:04d}",
            verification_reference=f"DEMOCTR{i + 1:06d}", verified_by=admin,
            verified_at=timezone.now())
        if i == 1:
            Commission.objects.filter(payment=payment).update(
                status="PAID", gateway_payment_id="pay_DEMO0002", paid_at=timezone.now())

    def equipment_purchase(self, customer, admin, patient, address):
        from apps.equipment.models import EquipmentRequest
        from apps.payments.models import Payment
        item = admin.equipment_items.get(name="Walker")
        unit, total = item.price_for("PURCHASE", 1, 1)
        eq = EquipmentRequest.objects.create(
            customer=customer, patient=patient, address=address, item=item,
            equipment_name=item.name, quantity=1, request_type="PURCHASE",
            unit_price=unit, total_amount=total, required_from=self.today - timedelta(days=3),
            status="DELIVERED", handled_by=admin)
        Payment.objects.create(
            customer=customer, equipment_request=eq, amount=total, payment_method="UPI",
            status="SUCCESS", paid_to=admin, utr_number="DEMOEQP000001",
            transaction_id="DEMO-EQP-0001", verification_reference="DEMOEQP000001",
            verified_by=admin, verified_at=timezone.now())

    def equipment_rent(self, customer, admin, patient, address):
        from apps.equipment.models import EquipmentRequest
        item = admin.equipment_items.get(name="Wheelchair")
        unit, total = item.price_for("RENT", 1, 10)
        EquipmentRequest.objects.create(
            customer=customer, patient=patient, address=address, item=item,
            equipment_name=item.name, quantity=1, request_type="RENT",
            rent_basis=item.rent_basis, duration_days=10, unit_price=unit,
            total_amount=total, required_from=self.today + timedelta(days=1),
            status="APPROVED", handled_by=admin)

    def pending_request(self, i, customer, patient, address):
        self.care_request(i, customer, patient, address,
                          self.services[(i + 4) % len(self.services)],
                          "PENDING", self.today + timedelta(days=3), 3)

    # ------------------------------------------------------------------
    def delete_dummy_data(self):
        from apps.administrators.models import AdministratorProfile, AdminRegionAssignment
        from apps.assignments.models import Assignment
        from apps.attendance.models import Attendance
        from apps.availability.models import CaretakerAvailability
        from apps.care_requests.models import CareRequest
        from apps.caretakers.models import CaretakerPayout, CaretakerProfile
        from apps.complaints.models import Complaint
        from apps.customers.models import CustomerAddress
        from apps.invoices.models import Invoice
        from apps.notifications.models import Notification
        from apps.patients.models import Patient
        from apps.payments.models import Payment
        from apps.ratings.models import Rating
        from apps.subscriptions.models import CustomerSubscription
        from apps.centers.models import CareCenter
        from apps.equipment.models import EquipmentItem, EquipmentRequest
        from apps.payments.models import Commission

        users = list(User.objects.filter(email__in=all_emails()).values_list("id", flat=True))
        if not users:
            return
        requests = CareRequest.objects.filter(customer_id__in=users)
        assignments = Assignment.objects.filter(care_request__in=requests)
        payments = Payment.objects.filter(customer_id__in=users)

        Rating.objects.filter(assignment__in=assignments).delete()
        Complaint.objects.filter(customer_id__in=users).delete()
        CaretakerPayout.objects.filter(caretaker_id__in=users).delete()
        Attendance.objects.filter(caretaker_id__in=users).delete()
        Commission.objects.filter(payer_id__in=users).delete()
        Invoice.objects.filter(payment__in=payments).delete()
        payments.delete()
        EquipmentRequest.objects.filter(customer_id__in=users).delete()
        EquipmentItem.objects.filter(owner_id__in=users).delete()
        assignments.delete()
        requests.delete()
        CareCenter.objects.filter(owner_id__in=users).delete()
        Patient.objects.filter(customer_id__in=users).delete()
        CustomerAddress.objects.filter(customer_id__in=users).delete()
        CustomerSubscription.objects.filter(customer_id__in=users).delete()
        CaretakerAvailability.objects.filter(caretaker_id__in=users).delete()
        CaretakerProfile.objects.filter(user_id__in=users).delete()
        AdminRegionAssignment.objects.filter(administrator__user_id__in=users).delete()
        AdministratorProfile.objects.filter(user_id__in=users).delete()
        Notification.objects.filter(recipient_id__in=users).delete()
        User.objects.filter(id__in=users).delete()

    def print_logins(self):
        self.stdout.write(self.style.SUCCESS("Dummy data created. Password for every user: "
                                             f"{PASSWORD}"))
        rows = [("SUPER_ADMIN", SUPER_ADMIN[0], f"{SUPER_ADMIN[1]} {SUPER_ADMIN[2]}", "-")]
        for role, people in (("CARETAKER_ADMIN", CARETAKER_ADMINS),
                             ("CARETAKER", CARETAKERS), ("CUSTOMER", CUSTOMERS)):
            rows += [(role, h, f"{f} {l}", d) for h, f, l, d, _ in people]
        for role, handle, name, district in rows:
            self.stdout.write(f"  {role:16} {email(handle):26} {name:20} {district}")
