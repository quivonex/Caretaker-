"""Who belongs to a caretaker admin's team.

A caretaker admin works only with the caretakers they registered
(CaretakerProfile.created_by). A super admin sees everybody."""
from django.db.models import Q

from .models import CaretakerProfile


def is_caretaker_admin(user):
    return getattr(user, "role", None) == "CARETAKER_ADMIN"


def team_profiles(user):
    qs = CaretakerProfile.objects.select_related("user")
    if is_caretaker_admin(user):
        qs = qs.filter(created_by=user)
    return qs


def team_user_ids(user):
    return list(team_profiles(user).values_list("user_id", flat=True))


def in_team(user, caretaker_user_id):
    if not is_caretaker_admin(user):
        return True
    return int(caretaker_user_id) in team_user_ids(user)


# ---------- API: my team with stats ----------
from decimal import Decimal  # noqa: E402

from django.db.models import Avg, Count, Sum  # noqa: E402
from django.utils import timezone  # noqa: E402
from rest_framework import status  # noqa: E402
from rest_framework.permissions import IsAuthenticated  # noqa: E402
from rest_framework.response import Response  # noqa: E402
from rest_framework.views import APIView  # noqa: E402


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
        rows = []
        for p in team_profiles(request.user).filter(is_active=True):
            uid = p.user_id
            jobs = Assignment.objects.filter(caretaker_id=uid, is_active=True)
            current = jobs.filter(status="ACCEPTED").select_related(
                "care_request__patient").first()
            pay = CaretakerPayout.objects.filter(caretaker_id=uid)
            data = CaretakerProfileSerializer(p, context={"request": request}).data
            data["stats"] = {
                "new_jobs": jobs.filter(status="ASSIGNED").count(),
                "active_jobs": jobs.filter(status="ACCEPTED").count(),
                "completed_jobs": jobs.filter(status="COMPLETED").count(),
                "present_days": Attendance.objects.filter(
                    caretaker_id=uid, status="PRESENT").count(),
                "checked_in_today": Attendance.objects.filter(
                    caretaker_id=uid, attendance_date=today,
                    check_in__isnull=False).exists(),
                "avg_rating": round(Rating.objects.filter(
                    caretaker_id=uid, is_active=True
                ).aggregate(a=Avg("rating"))["a"] or 0, 1),
                "payout_pending": str(pay.filter(status="PENDING").aggregate(
                    s=Sum("amount"))["s"] or Decimal("0.00")),
                "payout_paid": str(pay.filter(status="PAID").aggregate(
                    s=Sum("amount"))["s"] or Decimal("0.00")),
                "current_work": None if not current else {
                    "assignment_id": current.id,
                    "patient_name": current.care_request.patient.patient_name,
                    "work_status": current.work_status,
                    "work_status_label": current.get_work_status_display(),
                },
            }
            rows.append(data)
        return Response({"success": True, "count": len(rows), "data": rows})


# ---------- Register a caretaker with an e-mail OTP ----------
import secrets  # noqa: E402
from datetime import timedelta  # noqa: E402

from django.conf import settings  # noqa: E402
from django.core.mail import send_mail  # noqa: E402

REG_PURPOSE = "CARETAKER_REGISTRATION"


class SendCaretakerRegistrationOTPAPIView(APIView):
    """Admin enters the new caretaker's e-mail; an OTP is mailed to the
    caretaker. The caretaker tells the admin the OTP, which proves the
    e-mail is real before the account is created."""
    permission_classes = [IsAuthenticated]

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
        try:
            send_mail(
                subject="Caretaker - verify your email",
                message=(f"{admin_name} is registering you as a caretaker.\n"
                         f"Your OTP is {otp}. It is valid for 10 minutes.\n"
                         "Share it only with your caretaker admin."),
                from_email=settings.DEFAULT_FROM_EMAIL,
                recipient_list=[email],
                fail_silently=False,
            )
        except Exception:
            EmailOTP.objects.filter(email__iexact=email, purpose=REG_PURPOSE, otp=otp).delete()
            return Response({"success": False, "message": "Unable to send OTP. Please try again."},
                            status=status.HTTP_500_INTERNAL_SERVER_ERROR)
        return Response({"success": True, "message": f"OTP sent to {email}.",
                         "data": {"email": email, "expires_in_minutes": 10}})


def check_registration_otp(email, otp, consume=True):
    """True when the OTP for [email] is valid; marks it used if [consume]."""
    from apps.accounts.models import EmailOTP
    row = EmailOTP.objects.filter(
        email__iexact=(email or "").strip(), purpose=REG_PURPOSE,
        is_verified=False, otp=str(otp or "").strip(),
        expires_at__gte=timezone.now()).first()
    if not row:
        return False
    if not consume:
        return True
    row.is_verified = True
    row.save(update_fields=["is_verified"])
    return True


class VerifyCaretakerRegistrationOTPAPIView(APIView):
    """Step 2 of adding a caretaker: check the OTP before the form opens.
    The OTP stays valid until the account is created."""
    permission_classes = [IsAuthenticated]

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
