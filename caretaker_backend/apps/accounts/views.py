
from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from rest_framework.permissions import AllowAny
from rest_framework.throttling import ScopedRateThrottle

from django.contrib.auth import authenticate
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
from django.contrib.auth import get_user_model
from django.core.mail import send_mail
from django.utils import timezone

from .models import EmailOTP
from .otp import MESSAGES as OTP_MESSAGES, TOO_MANY, check_otp

from django.contrib.auth.password_validation import validate_password
from django.core.exceptions import ValidationError
from .serializers import ChangePasswordSerializer

class CustomerRegistrationAPIView(APIView):

    permission_classes = [AllowAny]
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = "auth"

    def post(self, request):

        serializer = CustomerRegistrationSerializer(
            data=request.data
        )

        if serializer.is_valid():

            user = serializer.save()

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
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = "auth"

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
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = "otp_send"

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

        try:
            send_mail(
                subject="Caretaker ERP - OTP Verification",
                message=(
                    f"Your OTP is {otp}.\n"
                    "This OTP is valid for 5 minutes.\n"
                    "Do not share this OTP with anyone."
                ),
                from_email=settings.DEFAULT_FROM_EMAIL,
                recipient_list=[email],
                fail_silently=False
            )

        except Exception:
            EmailOTP.objects.filter(
                email__iexact=email,
                purpose=purpose,
                otp=otp
            ).delete()

            return Response(
                {
                    "success": False,
                    "message": "Unable to send OTP. Please try again."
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
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = "otp_verify"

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
                    "message": OTP_MESSAGES[reason]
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

        return Response(
            {
                "success": True,
                "message": message,
                "data": {
                    "email": user.email,
                    "purpose": purpose,
                    "is_verified": user.is_verified
                }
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
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = "otp_verify"

    def post(self, request):

        email = request.data.get("email")
        new_password = request.data.get("new_password")
        confirm_password = request.data.get("confirm_password")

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

        # Check whether PASSWORD_RESET OTP was verified
        otp_record = EmailOTP.objects.filter(
            email__iexact=email,
            purpose=EmailOTP.Purpose.PASSWORD_RESET,
            is_verified=True
        ).order_by("-created_at").first()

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

        user.set_password(new_password)
        user.save(update_fields=["password"])

        # Delete used OTP after successful password reset
        EmailOTP.objects.filter(
            email__iexact=email,
            purpose=EmailOTP.Purpose.PASSWORD_RESET
        ).delete()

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

            return Response({
                "success": True,
                "message": "Password changed successfully."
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
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = "auth"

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
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = "auth"

    def post(self, request):
        phone = request.data.get("phone", "").strip()

        if not phone:
            return Response({
                "success": False,
                "message": "Phone number is required."
            }, status=status.HTTP_400_BAD_REQUEST)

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
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = "otp_send"

    def post(self, request):
        email = (request.data.get("email") or "").strip()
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
        try:
            send_mail(
                subject="Caretaker - login OTP",
                message=(f"Your login OTP is {otp}.\nIt is valid for 5 minutes.\n"
                         "Do not share this OTP with anyone."),
                from_email=settings.DEFAULT_FROM_EMAIL,
                recipient_list=[user.email],
                fail_silently=False,
            )
        except Exception:
            return Response({"success": False, "message": "Unable to send OTP. Please try again."},
                            status=status.HTTP_500_INTERNAL_SERVER_ERROR)
        return Response({"success": True, "message": message,
                         "data": {"email": email, "expires_in_minutes": 5}})


class LoginOTPVerifyAPIView(APIView):
    permission_classes = [AllowAny]
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = "otp_verify"

    def post(self, request):
        email = (request.data.get("email") or "").strip()
        otp = str(request.data.get("otp") or "").strip()
        row, reason = check_otp(email, EmailOTP.Purpose.LOGIN, otp)
        if not row:
            message = (OTP_MESSAGES[reason] if reason == TOO_MANY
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
