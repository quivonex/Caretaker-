"""Who belongs to a caretaker admin's team.

A caretaker admin works only with the caretakers they registered
(CaretakerProfile.created_by). A super admin sees everybody."""
from django.db.models import Avg, Q

from .models import CaretakerProfile


def is_caretaker_admin(user):
    return getattr(user, "role", None) == "CARETAKER_ADMIN"


def team_profiles(user):
    qs = CaretakerProfile.objects.select_related("user", "created_by")
    if is_caretaker_admin(user):
        qs = qs.filter(created_by=user)
    return qs


def team_user_ids(user):
    return list(team_profiles(user).values_list("user_id", flat=True))


def in_team(user, caretaker_user_id):
    if not is_caretaker_admin(user):
        return True
    return int(caretaker_user_id) in team_user_ids(user)


def own_assignments(user, queryset):
    """Assignments a caretaker admin may work with: requests they handle or
    caretakers of their team. A super admin gets all."""
    if not is_caretaker_admin(user):
        return queryset
    return queryset.filter(
        Q(care_request__handled_by=user)
        | Q(caretaker_id__in=team_user_ids(user)))


def own_payments(user, queryset):
    """Payments a caretaker admin may work with: paid to them, or for a
    request / instrument of theirs. Subscriptions and other money that the
    platform collects belong to the super admin, who gets all."""
    if not is_caretaker_admin(user):
        return queryset
    return queryset.filter(
        Q(paid_to=user)
        | Q(care_request__handled_by=user)
        | Q(equipment_request__item__owner=user))


# ---------- API: my team with stats ----------
from decimal import Decimal  # noqa: E402

from django.db.models import Avg, Count, Sum  # noqa: E402
from django.utils import timezone  # noqa: E402
from rest_framework import status  # noqa: E402
from rest_framework.permissions import IsAuthenticated  # noqa: E402
from rest_framework.response import Response  # noqa: E402
from rest_framework.views import APIView  # noqa: E402

from apps.common.pagination import paginate


class MyTeamAPIView(APIView):
    """Caretaker admin: every caretaker registered under them, with
    profile and work numbers. Super admin: all caretakers."""
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role not in ["SUPER_ADMIN", "CARETAKER_ADMIN"]:
            return Response({"success": False, "message": "Only Admin."},
                            status=status.HTTP_403_FORBIDDEN)
        from apps.assignments.models import Assignment
        from apps.attendance.models import Attendance
        from apps.ratings.models import Rating

        from .models import CaretakerPayout
        from .serializers import CaretakerProfileSerializer

        today = timezone.localdate()
        profiles, total = paginate(request, team_profiles(request.user).filter(
            is_active=True))
        profiles = list(profiles)
        ids = [p.user_id for p in profiles]

        from collections import defaultdict
        assignments_by_user = defaultdict(list)
        for a in Assignment.objects.filter(
            caretaker_id__in=ids, is_active=True
        ).select_related("care_request", "care_request__patient"):
            assignments_by_user[a.caretaker_id].append(a)

        payouts_by_user = defaultdict(list)
        for payout in CaretakerPayout.objects.filter(caretaker_id__in=ids):
            payouts_by_user[payout.caretaker_id].append(payout)

        attendance_by_user = defaultdict(list)
        for row in Attendance.objects.filter(caretaker_id__in=ids):
            attendance_by_user[row.caretaker_id].append(row)

        rating_totals = {
            row["caretaker_id"]: (row["avg"], row["count"])
            for row in Rating.objects.filter(
                caretaker_id__in=ids, is_active=True, is_approved=True
            ).values("caretaker_id").annotate(
                avg=Avg("rating"), count=Count("id"))
        }

        rows = []
        for p in profiles:
            uid = p.user_id
            jobs = assignments_by_user[uid]
            current = next((a for a in jobs if a.status == "ACCEPTED"), None)
            pay = payouts_by_user[uid]
            attendance = attendance_by_user[uid]
            rating = rating_totals.get(uid)
            data = CaretakerProfileSerializer(p, context={"request": request}).data
            data["stats"] = {
                "new_jobs": sum(a.status == "ASSIGNED" for a in jobs),
                "active_jobs": sum(a.status == "ACCEPTED" for a in jobs),
                "completed_jobs": sum(a.status == "COMPLETED" for a in jobs),
                "present_days": sum(a.status == "PRESENT" for a in attendance),
                "checked_in_today": any(
                    a.attendance_date == today and a.check_in is not None
                    for a in attendance),
                "avg_rating": round(rating[0] or 0, 1) if rating else 0,
                "payout_pending": str(sum(
                    (x.amount for x in pay if x.status == "PENDING"),
                    Decimal("0.00"))),
                "payout_paid": str(sum(
                    (x.amount for x in pay if x.status == "PAID"),
                    Decimal("0.00"))),
                "current_work": None if not current else {
                    "assignment_id": current.id,
                    "patient_name": current.care_request.patient.patient_name,
                    "work_status": current.work_status,
                    "work_status_label": current.get_work_status_display(),
                },
            }
            rows.append(data)
        return Response({"success": True, "count": total, "data": rows})


# ---------- Register a caretaker with an e-mail OTP ----------
import secrets  # noqa: E402
from datetime import timedelta  # noqa: E402

from django.conf import settings  # noqa: E402

from apps.accounts.throttles import (  # noqa: E402
    OTPSendEmailThrottle,
    OTPVerifyEmailThrottle,
)

REG_PURPOSE = "CARETAKER_REGISTRATION"


class SendCaretakerRegistrationOTPAPIView(APIView):
    """Admin enters the new caretaker's e-mail; an OTP is mailed to the
    caretaker. The caretaker tells the admin the OTP, which proves the
    e-mail is real before the account is created."""
    permission_classes = [IsAuthenticated]
    throttle_classes = [OTPSendEmailThrottle]

    def post(self, request):
        if request.user.role not in ["SUPER_ADMIN", "CARETAKER_ADMIN"]:
            return Response({"success": False, "message": "Only Admin."},
                            status=status.HTTP_403_FORBIDDEN)
        from apps.accounts.models import EmailOTP, User
        email = (request.data.get("email") or "").strip().lower()
        if not email or "@" not in email:
            return Response({"success": False, "message": "Valid email is required."},
                            status=status.HTTP_400_BAD_REQUEST)
        if User.objects.filter(email__iexact=email).exists():
            return Response({"success": False,
                             "message": "An account with this email already exists."},
                            status=status.HTTP_400_BAD_REQUEST)
        otp = str(secrets.randbelow(900000) + 100000)
        EmailOTP.objects.filter(email__iexact=email, purpose=REG_PURPOSE,
                                is_verified=False).delete()
        EmailOTP.objects.create(email=email, otp=otp, purpose=REG_PURPOSE,
                                expires_at=timezone.now() + timedelta(minutes=10))
        admin_name = request.user.get_full_name() or request.user.email
        from apps.accounts.emails import failure_message, send_otp_email
        ok, error = send_otp_email(
            email, otp, "Caretaker - verify your email",
            f"{admin_name} is registering you as a caretaker. "
            "Share this OTP only with your caretaker admin.", 10)
        if not ok:
            from apps.accounts.otp import hash_otp
            EmailOTP.objects.filter(
                email__iexact=email, purpose=REG_PURPOSE,
                otp=hash_otp(otp)).delete()
            return Response({"success": False, "message": failure_message(error)},
                            status=status.HTTP_500_INTERNAL_SERVER_ERROR)
        return Response({"success": True, "message": f"OTP sent to {email}.",
                         "data": {"email": email, "expires_in_minutes": 10}})


def check_registration_otp(email, otp, consume=True):
    """True when the OTP for [email] is valid; marks it used if [consume]."""
    from apps.accounts.otp import check_otp
    row, _ = check_otp(email, REG_PURPOSE, otp, consume=consume)
    return row is not None


class VerifyCaretakerRegistrationOTPAPIView(APIView):
    """Step 2 of adding a caretaker: check the OTP before the form opens.
    The OTP stays valid until the account is created."""
    permission_classes = [IsAuthenticated]
    throttle_classes = [OTPVerifyEmailThrottle]

    def post(self, request):
        if request.user.role not in ["SUPER_ADMIN", "CARETAKER_ADMIN"]:
            return Response({"success": False, "message": "Only Admin."},
                            status=status.HTTP_403_FORBIDDEN)
        email = (request.data.get("email") or "").strip().lower()
        if not check_registration_otp(email, request.data.get("otp"), consume=False):
            return Response({"success": False,
                             "message": "Invalid or expired OTP."},
                            status=status.HTTP_400_BAD_REQUEST)
        from .serializers import next_employee_code
        return Response({"success": True, "message": "Email verified.",
                         "data": {"email": email,
                                  "employee_code": next_employee_code()}})
