
from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from rest_framework.permissions import AllowAny

from django.contrib.auth import authenticate
from django.core.exceptions import ValidationError
from rest_framework_simplejwt.exceptions import TokenError
from rest_framework_simplejwt.tokens import RefreshToken

from .serializers import CustomerRegistrationSerializer
from rest_framework.permissions import AllowAny, IsAuthenticated
from .serializers import (
    CustomerRegistrationSerializer,
    UpdateProfileSerializer
)


import secrets
from datetime import timedelta

from django.conf import settings
from django.core import signing
from django.db import transaction
from django.contrib.auth import get_user_model
from apps.accounts.emails import failure_message, send_otp_email
from django.utils import timezone

from .models import EmailOTP
from .otp import MESSAGES, TOO_MANY, check_otp
from .phones import normalize_phone
from .sessions import new_tokens
from .throttles import (
    AuthIPThrottle,
    CheckAddressThrottle,
    LoginEmailThrottle,
    OTPSendEmailThrottle,
    OTPSendIPThrottle,
    OTPVerifyEmailThrottle,
    OTPVerifyIPThrottle,
)

from django.contrib.auth.password_validation import validate_password
from django.core.exceptions import ValidationError
from .serializers import ChangePasswordSerializer

# Signs the one-time token that verify-otp/ gives for reset-password/.
RESET_TOKEN_SALT = "accounts.password-reset"


class CustomerRegistrationAPIView(APIView):

    permission_classes = [AllowAny]
    throttle_classes = [AuthIPThrottle]

    def post(self, request):

        serializer = CustomerRegistrationSerializer(
            data=request.data
        )

        if serializer.is_valid():

            try:
                user = serializer.save()
            except ValidationError:
                return Response({
                    "success": False,
                    "message": "Email or phone is already registered."
                }, status=status.HTTP_400_BAD_REQUEST)

            return Response(
                {
                    "success": True,
                    "message": "Customer registered successfully.",
                    "data": {
                        "id": user.id,
                        "first_name": user.first_name,
                        "last_name": user.last_name,
                        "email": user.email,
                        "phone": user.phone,
                        "role": user.role,
                        "is_verified": user.is_verified,
                    }
                },
                status=status.HTTP_201_CREATED
            )

        return Response(
            {
                "success": False,
                "message": "Customer registration failed.",
                "errors": serializer.errors
            },
            status=status.HTTP_400_BAD_REQUEST
        )



#  login api 

class CustomerLoginAPIView(APIView):

    permission_classes = [AllowAny]
    throttle_classes = [AuthIPThrottle, LoginEmailThrottle]

    def post(self, request):

        email = request.data.get("email")
        password = request.data.get("password")

        if not email or not password:
            return Response(
                {
                    "success": False,
                    "message": "Email and password are required."
                },
                status=status.HTTP_400_BAD_REQUEST
            )

        user = authenticate(
            request,
            username=email,
            password=password
        )

        if user is None:
            return Response(
                {
                    "success": False,
                    "message": "Invalid email or password."
                },
                status=status.HTTP_401_UNAUTHORIZED
            )

        if not user.is_active:
            return Response(
                {
                    "success": False,
                    "message": "Your account is inactive."
                },
                status=status.HTTP_403_FORBIDDEN
            )

        refresh = RefreshToken.for_user(user)
        from apps.audit_logs.helpers import log_action
        log_action(request, "LOGIN", "ACCOUNTS", user, "Signed in.")

        return Response(
            {
                "success": True,
                "message": "Login successful.",
                "data": {
                    "user": {
                        "id": user.id,
                        "first_name": user.first_name,
                        "last_name": user.last_name,
                        "email": user.email,
                        "phone": user.phone,
                        "role": user.role,
                        "is_verified": user.is_verified
                    },
                    "tokens": {
                        "refresh": str(refresh),
                        "access": str(refresh.access_token)
                    }
                }
            },
            status=status.HTTP_200_OK
        )
        
        
        
        # ==========================================================
# API NAME: My Profile API
# API TYPE: USER PROFILE
# ACCESS: ALL AUTHENTICATED USERS
# USED BY:
#   1. CUSTOMER MOBILE APP
#   2. CARETAKER MOBILE APP
#   3. CARETAKER ADMIN PANEL
#   4. SUPER ADMIN PANEL
# METHOD: POST
# AUTHENTICATION: JWT REQUIRED
# ==========================================================

class MyProfileAPIView(APIView):

    permission_classes = [IsAuthenticated]

    def post(self, request):

        user = request.user

        return Response(
            {
                "success": True,
                "message": "Profile fetched successfully.",
                "data": {
                    "id": user.id,
                    "first_name": user.first_name,
                    "last_name": user.last_name,
                    "email": user.email,
                    "phone": user.phone,
                    "role": user.role,
                    "is_verified": user.is_verified,
                    "is_active": user.is_active,
                    "created_at": user.created_at,
                }
            },
            status=status.HTTP_200_OK
        )



# ==========================================================
# API NAME: Update Profile API
# API TYPE: PROFILE MANAGEMENT
# ACCESS: ALL AUTHENTICATED USERS
# USED BY:
#   1. CUSTOMER MOBILE APP
#   2. CARETAKER MOBILE APP
#   3. CARETAKER ADMIN PANEL
#   4. SUPER ADMIN PANEL
# METHOD: POST
# AUTHENTICATION: JWT REQUIRED
# ==========================================================

class UpdateProfileAPIView(APIView):

    permission_classes = [IsAuthenticated]

    def post(self, request):

        serializer = UpdateProfileSerializer(
            instance=request.user,
            data=request.data,
            partial=True
        )

        if serializer.is_valid():

            user = serializer.save()

            return Response(
                {
                    "success": True,
                    "message": "Profile updated successfully.",
                    "data": {
                        "id": user.id,
                        "first_name": user.first_name,
                        "last_name": user.last_name,
                        "email": user.email,
                        "phone": user.phone,
                        "role": user.role,
                        "is_verified": user.is_verified,
                    }
                },
                status=status.HTTP_200_OK
            )

        return Response(
            {
                "success": False,
                "message": "Profile update failed.",
                "errors": serializer.errors
            },
            status=status.HTTP_400_BAD_REQUEST
        )
        
        
        
        # ==========================================================
# API NAME: Send OTP API
# ACCESS: PUBLIC
# USED BY:
#   1. CUSTOMER MOBILE APP
#   2. CARETAKER MOBILE APP
#   3. CARETAKER ADMIN PANEL
#   4. SUPER ADMIN PANEL
# PURPOSE: EMAIL VERIFICATION / PASSWORD RESET
# METHOD: POST
# AUTHENTICATION: NOT REQUIRED
# ==========================================================

class SendOTPAPIView(APIView):

    permission_classes = [AllowAny]
    throttle_classes = [OTPSendIPThrottle, OTPSendEmailThrottle]

    def post(self, request):

        email = request.data.get("email")
        purpose = request.data.get("purpose")

        if not email or not purpose:
            return Response(
                {
                    "success": False,
                    "message": "Email and purpose are required."
                },
                status=status.HTTP_400_BAD_REQUEST
            )

        allowed_purposes = [
            EmailOTP.Purpose.EMAIL_VERIFICATION,
            EmailOTP.Purpose.PASSWORD_RESET
        ]

        if purpose not in allowed_purposes:
            return Response(
                {
                    "success": False,
                    "message": "Invalid OTP purpose."
                },
                status=status.HTTP_400_BAD_REQUEST
            )

        User = get_user_model()

        user = User.objects.filter(email__iexact=email).first()

        if not user:
            return Response(
                {
                    "success": False,
                    "message": "No account found with this email."
                },
                status=status.HTTP_404_NOT_FOUND
            )

        if purpose == EmailOTP.Purpose.EMAIL_VERIFICATION and user.is_verified:
            return Response(
                {
                    "success": False,
                    "message": "Email is already verified."
                },
                status=status.HTTP_400_BAD_REQUEST
            )

        otp = str(secrets.randbelow(900000) + 100000)

        EmailOTP.objects.filter(
            email__iexact=email,
            purpose=purpose,
            is_verified=False
        ).delete()

        EmailOTP.objects.create(
            email=email,
            otp=otp,
            purpose=purpose,
            expires_at=timezone.now() + timedelta(minutes=5)
        )

        intro = (
            "Use this OTP to reset your Caretaker password."
            if purpose == EmailOTP.Purpose.PASSWORD_RESET
            else "Use this OTP to verify your Caretaker e-mail address."
        )
        ok, error = send_otp_email(email, otp, "Caretaker - OTP verification", intro, 5)
        if not ok:
            EmailOTP.objects.filter(
                email__iexact=email,
                purpose=purpose,
                otp=otp
            ).delete()

            return Response(
                {
                    "success": False,
                    "message": failure_message(error)
                },
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )

        return Response(
            {
                "success": True,
                "message": "OTP sent successfully.",
                "data": {
                    "email": email,
                    "purpose": purpose,
                    "expires_in_minutes": 5
                }
            },
            status=status.HTTP_200_OK
        )
        
        
        
        # ==========================================================
# API NAME: Verify OTP API
# ACCESS: PUBLIC
# USED BY:
#   1. CUSTOMER MOBILE APP
#   2. CARETAKER MOBILE APP
#   3. CARETAKER ADMIN PANEL
#   4. SUPER ADMIN PANEL
# PURPOSE: EMAIL VERIFICATION / PASSWORD RESET
# METHOD: POST
# AUTHENTICATION: NOT REQUIRED
# ==========================================================

class VerifyOTPAPIView(APIView):

    permission_classes = [AllowAny]
    throttle_classes = [OTPVerifyIPThrottle, OTPVerifyEmailThrottle]

    def post(self, request):

        email = request.data.get("email")
        otp = request.data.get("otp")
        purpose = request.data.get("purpose")

        if not email or not otp or not purpose:
            return Response(
                {
                    "success": False,
                    "message": "Email, OTP and purpose are required."
                },
                status=status.HTTP_400_BAD_REQUEST
            )

        allowed_purposes = [
            EmailOTP.Purpose.EMAIL_VERIFICATION,
            EmailOTP.Purpose.PASSWORD_RESET
        ]

        if purpose not in allowed_purposes:
            return Response(
                {
                    "success": False,
                    "message": "Invalid OTP purpose."
                },
                status=status.HTTP_400_BAD_REQUEST
            )

        otp_record, reason = check_otp(email, purpose, otp)

        if not otp_record:
            return Response(
                {
                    "success": False,
                    "message": MESSAGES[reason]
                },
                status=status.HTTP_400_BAD_REQUEST
            )

        User = get_user_model()

        user = User.objects.filter(
            email__iexact=email
        ).first()

        if not user:
            return Response(
                {
                    "success": False,
                    "message": "User not found."
                },
                status=status.HTTP_404_NOT_FOUND
            )

        if purpose == EmailOTP.Purpose.EMAIL_VERIFICATION:
            user.is_verified = True
            user.save(update_fields=["is_verified"])

            message = "Email verified successfully."

        else:
            message = "OTP verified successfully. You can reset your password."

        data = {
            "email": user.email,
            "purpose": purpose,
            "is_verified": user.is_verified
        }
        if purpose == EmailOTP.Purpose.PASSWORD_RESET:
            # Proof for reset-password/ that this device entered the OTP.
            data["reset_token"] = signing.dumps(
                {"otp_id": otp_record.id}, salt=RESET_TOKEN_SALT)

        return Response(
            {
                "success": True,
                "message": message,
                "data": data
            },
            status=status.HTTP_200_OK
        )
        
        
        
        # ==========================================================
# API NAME: Reset Password API
# API TYPE: AUTHENTICATION / PASSWORD MANAGEMENT
# ACCESS: PUBLIC
# USED BY:
#   1. CUSTOMER MOBILE APP
#   2. CARETAKER MOBILE APP
#   3. CARETAKER ADMIN PANEL
#   4. SUPER ADMIN PANEL
# PURPOSE: RESET FORGOTTEN PASSWORD AFTER OTP VERIFICATION
# METHOD: POST
# AUTHENTICATION: NOT REQUIRED
# ==========================================================

class ResetPasswordAPIView(APIView):

    permission_classes = [AllowAny]
    throttle_classes = [OTPVerifyIPThrottle, OTPVerifyEmailThrottle]

    def post(self, request):

        email = request.data.get("email")
        new_password = request.data.get("new_password")
        confirm_password = request.data.get("confirm_password")
        reset_token = request.data.get("reset_token")

        if not email or not new_password or not confirm_password:
            return Response(
                {
                    "success": False,
                    "message": "Email, new password and confirm password are required."
                },
                status=status.HTTP_400_BAD_REQUEST
            )

        if new_password != confirm_password:
            return Response(
                {
                    "success": False,
                    "message": "Passwords do not match."
                },
                status=status.HTTP_400_BAD_REQUEST
            )

        User = get_user_model()

        user = User.objects.filter(email__iexact=email).first()

        if not user:
            return Response(
                {
                    "success": False,
                    "message": "User not found."
                },
                status=status.HTTP_404_NOT_FOUND
            )

        # Only the device that entered the OTP has the reset token.
        try:
            otp_id = signing.loads(
                str(reset_token or ""), salt=RESET_TOKEN_SALT
            )["otp_id"]
        except signing.BadSignature:
            otp_id = None

        otp_record = EmailOTP.objects.filter(
            id=otp_id,
            email__iexact=email,
            purpose=EmailOTP.Purpose.PASSWORD_RESET,
            is_verified=True
        ).first()

        if not otp_record:
            return Response(
                {
                    "success": False,
                    "message": "Please verify your password reset OTP first."
                },
                status=status.HTTP_400_BAD_REQUEST
            )

        if timezone.now() > otp_record.expires_at:
            otp_record.delete()

            return Response(
                {
                    "success": False,
                    "message": "OTP verification expired. Please request a new OTP."
                },
                status=status.HTTP_400_BAD_REQUEST
            )

        try:
            validate_password(new_password, user=user)
        except ValidationError as error:
            return Response(
                {
                    "success": False,
                    "message": "Password validation failed.",
                    "errors": error.messages
                },
                status=status.HTTP_400_BAD_REQUEST
            )

        with transaction.atomic():
            # Deleting the OTP makes the reset token usable only once.
            used, _ = EmailOTP.objects.filter(id=otp_record.id).delete()
            if used:
                user.set_password(new_password)
                user.save(update_fields=["password"])
                from apps.audit_logs.helpers import log_action
                log_action(request, "UPDATE", "ACCOUNTS", user,
                           "Password changed.")
                EmailOTP.objects.filter(
                    email__iexact=email,
                    purpose=EmailOTP.Purpose.PASSWORD_RESET
                ).delete()

        if not used:
            return Response(
                {
                    "success": False,
                    "message": "Please verify your password reset OTP first."
                },
                status=status.HTTP_400_BAD_REQUEST
            )

        return Response(
            {
                "success": True,
                "message": "Password reset successfully. Please login with your new password.",
                "data": {
                    "email": user.email,
                    "role": user.role
                }
            },
            status=status.HTTP_200_OK
        )
        
        
        
        # ==========================================================
# API NAME: Change Password API
# ACCESS: All Authenticated Users
# USED BY:
# 1. Customer Mobile App
# 2. Caretaker Mobile App
# 3. Caretaker Admin Panel
# 4. Super Admin Panel
# PURPOSE: Change password of logged-in user
# METHOD: POST
# AUTHENTICATION: Bearer Token Required
# ==========================================================

class ChangePasswordAPIView(APIView):

    permission_classes = [IsAuthenticated]

    def post(self, request):

        serializer = ChangePasswordSerializer(
            data=request.data,
            context={"request": request}
        )

        if serializer.is_valid():

            user = request.user
            user.set_password(serializer.validated_data["new_password"])
            user.save(update_fields=["password"])
            from apps.audit_logs.helpers import log_action
            log_action(request, "UPDATE", "ACCOUNTS", user,
                       "Password changed.")

            return Response({
                "success": True,
                "message": "Password changed successfully.",
                # Every older token of this user has just stopped working;
                # these keep the device that changed the password signed in.
                "data": {"tokens": new_tokens(user)}
            }, status=status.HTTP_200_OK)

        return Response({
            "success": False,
            "message": "Password change failed.",
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)
        
        
        
        # =====================================================
# API 13: CHECK EMAIL
# For: Customer Mobile App, Caretaker Mobile App
# =====================================================

class CheckEmailAPIView(APIView):
    permission_classes = [AllowAny]
    throttle_classes = [CheckAddressThrottle]

    def post(self, request):
        email = request.data.get("email", "").strip().lower()

        if not email:
            return Response({
                "success": False,
                "message": "Email is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        User = get_user_model()
        exists = User.objects.filter(email__iexact=email).exists()

        return Response({
            "success": True,
            "exists": exists,
            "available": not exists,
            "message": (
                "Email is already registered."
                if exists else "Email is available."
            )
        }, status=status.HTTP_200_OK)
        
        
        # =====================================================
# API 14: CHECK PHONE
# For: Customer Mobile App, Caretaker Mobile App
# =====================================================

class CheckPhoneAPIView(APIView):
    permission_classes = [AllowAny]
    throttle_classes = [CheckAddressThrottle]

    def post(self, request):
        phone = request.data.get("phone", "")
        if not phone:
            return Response({
                "success": False,
                "message": "Phone number is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            phone = normalize_phone(phone)
        except ValueError as exc:
            return Response({"success": False, "message": str(exc)},
                            status=status.HTTP_400_BAD_REQUEST)
        User = get_user_model()
        exists = User.objects.filter(phone=phone).exists()

        return Response({
            "success": True,
            "exists": exists,
            "available": not exists,
            "message": (
                "Phone number is already registered."
                if exists else "Phone number is available."
            )
        }, status=status.HTTP_200_OK)
        
        
        
        

# ==========================================================
# Login with an OTP sent by e-mail (any active user).
#   1. POST login/send-otp/   {email}
#   2. POST login/verify-otp/ {email, otp}  -> same response as login/
# ==========================================================
class LoginOTPSendAPIView(APIView):
    permission_classes = [AllowAny]
    throttle_classes = [OTPSendIPThrottle, OTPSendEmailThrottle]

    def post(self, request):
        email = (request.data.get("email") or "").strip()
        if not email:
            return Response({"success": False, "message": "Email is required."},
                            status=status.HTTP_400_BAD_REQUEST)
        User = get_user_model()
        user = User.objects.filter(email__iexact=email, is_active=True).first()
        # Same answer whether or not the account exists.
        message = "If this email is registered, an OTP has been sent."
        if not user:
            return Response({"success": True, "message": message})
        otp = str(secrets.randbelow(900000) + 100000)
        EmailOTP.objects.filter(email__iexact=user.email, purpose=EmailOTP.Purpose.LOGIN,
                                is_verified=False).delete()
        EmailOTP.objects.create(email=user.email, otp=otp, purpose=EmailOTP.Purpose.LOGIN,
                                expires_at=timezone.now() + timedelta(minutes=5))
        ok, error = send_otp_email(user.email, otp, "Caretaker - login OTP",
                                   "Use this OTP to sign in to Caretaker.", 5)
        if not ok:
            return Response({"success": False, "message": failure_message(error)},
                            status=status.HTTP_500_INTERNAL_SERVER_ERROR)
        return Response({"success": True, "message": message,
                         "data": {"email": email, "expires_in_minutes": 5}})


class LoginOTPVerifyAPIView(APIView):
    permission_classes = [AllowAny]
    throttle_classes = [OTPVerifyIPThrottle, OTPVerifyEmailThrottle]

    def post(self, request):
        email = (request.data.get("email") or "").strip()
        otp = str(request.data.get("otp") or "").strip()
        row, reason = check_otp(email, EmailOTP.Purpose.LOGIN, otp)
        if not row:
            message = (MESSAGES[reason] if reason == TOO_MANY
                       else "Invalid or expired OTP.")
            return Response({"success": False, "message": message},
                            status=status.HTTP_400_BAD_REQUEST)
        User = get_user_model()
        user = User.objects.filter(email__iexact=email, is_active=True).first()
        if not user:
            return Response({"success": False, "message": "Invalid or expired OTP."},
                            status=status.HTTP_400_BAD_REQUEST)
        if not user.is_verified:
            user.is_verified = True
            user.save(update_fields=["is_verified"])
        refresh = RefreshToken.for_user(user)
        from apps.audit_logs.helpers import log_action
        log_action(request, "LOGIN", "ACCOUNTS", user, "Signed in with OTP.")
        return Response({
            "success": True,
            "message": "Login successful.",
            "data": {
                "user": {
                    "id": user.id, "first_name": user.first_name,
                    "last_name": user.last_name, "email": user.email,
                    "phone": user.phone, "role": user.role,
                    "is_verified": user.is_verified,
                },
                "tokens": {"refresh": str(refresh), "access": str(refresh.access_token)},
            },
        })


# ==========================================================
# Logout: POST logout/ {refresh}. The refresh token stops working, so the
# session cannot be continued. No access token is needed (it may have
# expired); having the refresh token is the proof.
# ==========================================================
class LogoutAPIView(APIView):
    authentication_classes = []
    permission_classes = [AllowAny]
    throttle_classes = [AuthIPThrottle]

    def post(self, request):
        refresh = request.data.get("refresh")
        if not refresh:
            return Response({"success": False, "message": "refresh is required."},
                            status=status.HTTP_400_BAD_REQUEST)
        token = None
        try:
            token = RefreshToken(str(refresh))
            token.blacklist()
        except TokenError:
            pass  # Expired or already signed out: nothing left to end.
        if token is not None:
            from apps.accounts.models import User
            from apps.audit_logs.helpers import log_action
            user = User.objects.filter(id=token.get("user_id")).first()
            if user:
                log_action(request, "LOGOUT", "ACCOUNTS", user,
                           "Signed out.")
        return Response({"success": True, "message": "Logged out successfully."})
