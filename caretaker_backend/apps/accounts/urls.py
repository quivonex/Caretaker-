
from django.urls import path

from .views import (
    CustomerRegistrationAPIView,
    CustomerLoginAPIView,
    MyProfileAPIView,
    UpdateProfileAPIView,
    SendOTPAPIView,
    VerifyOTPAPIView,
    ResetPasswordAPIView,
    ChangePasswordAPIView,
)
from .views import CheckEmailAPIView
from .sessions import SessionRefreshView
from .views import CheckPhoneAPIView, LoginOTPSendAPIView, LoginOTPVerifyAPIView, LogoutAPIView

urlpatterns = [
    path(
        "register/",
        CustomerRegistrationAPIView.as_view(),
        name="customer-register"
    ),
    
     path(
        "login/",
        CustomerLoginAPIView.as_view(),
        name="customer-login"
    ),
        # ALL USERS - My Profile
    # CUSTOMER APP
    # CARETAKER APP
    # CARETAKER ADMIN PANEL
    # SUPER ADMIN PANEL
    path(
        "profile/",
        MyProfileAPIView.as_view(),
        name="my-profile"
    ),
    
        # ALL USERS - Update Profile
    path(
        "update-profile/",
        UpdateProfileAPIView.as_view(),
        name="update-profile"
    ),
    
        # PUBLIC API - Send Email OTP
    # CUSTOMER APP / CARETAKER APP / ADMIN PANELS
    path(
        "send-otp/",
        SendOTPAPIView.as_view(),
        name="send-otp"
    ),
    
    # PUBLIC API - Verify Email OTP
# CUSTOMER APP / CARETAKER APP / ADMIN PANELS
path(
    "verify-otp/",
    VerifyOTPAPIView.as_view(),
    name="verify-otp"
),

    # PUBLIC API - Reset Password
    # CUSTOMER APP / CARETAKER APP / ADMIN PANELS
    path(
        "reset-password/",
        ResetPasswordAPIView.as_view(),
        name="reset-password"
    ),
    
    
    path("change-password/", ChangePasswordAPIView.as_view(), name="change-password"),
    
    # ==========================================================
# API NAME: Refresh Token API
# API NUMBER: 09
# ACCESS: Public (Valid Refresh Token Required)
# USED BY:
# 1. Customer Mobile App
# 2. Caretaker Mobile App
# 3. Caretaker Admin Panel
# 4. Super Admin Panel
# PURPOSE: Generate a new Access Token using Refresh Token
# METHOD: POST
# AUTHENTICATION: Refresh Token (No Bearer Access Token)
# ==========================================================
path(
    "token/refresh/",
    SessionRefreshView.as_view(),
    name="token-refresh"
),

path("logout/", LogoutAPIView.as_view(), name="logout"),
path("check-email/", CheckEmailAPIView.as_view(), name="check-email"),
path("login/send-otp/", LoginOTPSendAPIView.as_view(), name="login-send-otp"),
path("login/verify-otp/", LoginOTPVerifyAPIView.as_view(), name="login-verify-otp"),
path("check-phone/", CheckPhoneAPIView.as_view(), name="check-phone"),

]


