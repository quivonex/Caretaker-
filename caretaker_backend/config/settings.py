
import os
from pathlib import Path
from datetime import timedelta
from dotenv import load_dotenv

BASE_DIR = Path(__file__).resolve().parent.parent

# Environment Variables
load_dotenv(BASE_DIR / ".env")

# Security
SECRET_KEY = os.getenv("SECRET_KEY")
DEBUG = os.getenv("DEBUG", "False").lower() == "true"

if DEBUG:
    ALLOWED_HOSTS = ["*"]
    CORS_ALLOW_ALL_ORIGINS = True
else:
    allowed_hosts = os.getenv("ALLOWED_HOSTS", "").strip()
    cors_origins = os.getenv("CORS_ALLOWED_ORIGINS", "").strip()
    if not allowed_hosts or not cors_origins:
        raise RuntimeError(
            "ALLOWED_HOSTS and CORS_ALLOWED_ORIGINS are required when DEBUG=False."
        )
    ALLOWED_HOSTS = [x.strip() for x in allowed_hosts.split(",") if x.strip()]
    CORS_ALLOW_ALL_ORIGINS = False
    CORS_ALLOWED_ORIGINS = [
        x.strip() for x in cors_origins.split(",") if x.strip()
    ]
    SESSION_COOKIE_SECURE = True
    CSRF_COOKIE_SECURE = True

SECURE_SSL_REDIRECT = os.getenv("SECURE_SSL_REDIRECT", "False").lower() == "true"
proxy_header = os.getenv("SECURE_PROXY_SSL_HEADER", "").strip()
if proxy_header:
    SECURE_PROXY_SSL_HEADER = tuple(proxy_header.split(",", 1))

# Applications
INSTALLED_APPS = [
    # Django Apps
    "django.contrib.admin",
    "django.contrib.auth",
    "django.contrib.contenttypes",
    "django.contrib.sessions",
    "django.contrib.messages",
    "django.contrib.staticfiles",

    # Third Party Apps
    "rest_framework",
    "rest_framework_simplejwt",
    "corsheaders",
    "django_filters",

    # Caretaker ERP Apps
    "apps.accounts",
    "apps.customers",
    "apps.caretakers",
    "apps.administrators",
    "apps.locations",
    "apps.patients",
    "apps.care_requests",
    "apps.assignments",
    "apps.services",
    "apps.availability",
    "apps.attendance",
    "apps.subscriptions",
    "apps.payments",
    "apps.invoices",
    "apps.ratings",
    "apps.performance",
    "apps.complaints",
    "apps.notifications",
    "apps.documents",
    "apps.reports",
    "apps.audit_logs",
    "apps.service_tracking",
    "apps.ai_assistant",
    "apps.equipment",
    "apps.centers",
    

    'rest_framework_simplejwt.token_blacklist',
    
]

# Middleware
MIDDLEWARE = [
    "django.middleware.security.SecurityMiddleware",
    "django.contrib.sessions.middleware.SessionMiddleware",
    "corsheaders.middleware.CorsMiddleware",
    "django.middleware.common.CommonMiddleware",
    "django.middleware.csrf.CsrfViewMiddleware",
    "django.contrib.auth.middleware.AuthenticationMiddleware",
    "django.contrib.messages.middleware.MessageMiddleware",
    "django.middleware.clickjacking.XFrameOptionsMiddleware",
]

ROOT_URLCONF = "config.urls"

# Templates
TEMPLATES = [
    {
        "BACKEND": "django.template.backends.django.DjangoTemplates",
        "DIRS": [],
        "APP_DIRS": True,
        "OPTIONS": {
            "context_processors": [
                "django.template.context_processors.debug",
                "django.template.context_processors.request",
                "django.contrib.auth.context_processors.auth",
                "django.contrib.messages.context_processors.messages",
            ],
        },
    },
]

WSGI_APPLICATION = "config.wsgi.application"
AUTH_USER_MODEL = "accounts.User"

ASGI_APPLICATION = "config.asgi.application"

# MySQL Database
DATABASES = {
    "default": {
        "ENGINE": "django.db.backends.mysql",
        "NAME": os.getenv("DB_NAME"),
        "USER": os.getenv("DB_USER"),
        "PASSWORD": os.getenv("DB_PASSWORD"),
        "HOST": os.getenv("DB_HOST", "127.0.0.1"),
        "PORT": os.getenv("DB_PORT", "3306"),
        "OPTIONS": {
            "charset": "utf8mb4",
        },
    }
}

# Password Validation
AUTH_PASSWORD_VALIDATORS = [
    {
        "NAME": "django.contrib.auth.password_validation.UserAttributeSimilarityValidator",
    },
    {
        "NAME": "django.contrib.auth.password_validation.MinimumLengthValidator",
    },
    {
        "NAME": "django.contrib.auth.password_validation.CommonPasswordValidator",
    },
    {
        "NAME": "django.contrib.auth.password_validation.NumericPasswordValidator",
    },
]

# Django REST Framework
REST_FRAMEWORK = {
    "DEFAULT_AUTHENTICATION_CLASSES": [
        "rest_framework_simplejwt.authentication.JWTAuthentication",
    ],
    "DEFAULT_PERMISSION_CLASSES": [
        "rest_framework.permissions.IsAuthenticated",
    ],
    "EXCEPTION_HANDLER": "apps.common.exceptions.project_exception_handler",
    "DEFAULT_FILTER_BACKENDS": [
        "django_filters.rest_framework.DjangoFilterBackend",
        "rest_framework.filters.SearchFilter",
        "rest_framework.filters.OrderingFilter",
    ],
    "DEFAULT_THROTTLE_CLASSES": [
        "rest_framework.throttling.UserRateThrottle",
        "rest_framework.throttling.AnonRateThrottle",
    ],
    # Limits for sign-in and OTP requests (apps/accounts/throttles.py).
    "DEFAULT_THROTTLE_RATES": {
        "auth_ip": os.getenv("THROTTLE_AUTH_IP", "60/min"),
        "login_email": os.getenv("THROTTLE_LOGIN_EMAIL", "10/min"),
        "otp_send_ip": os.getenv("THROTTLE_OTP_SEND_IP", "30/hour"),
        "otp_send_email": os.getenv("THROTTLE_OTP_SEND_EMAIL", "5/hour"),
        "otp_verify_ip": os.getenv("THROTTLE_OTP_VERIFY_IP", "60/hour"),
        "otp_verify_email": os.getenv("THROTTLE_OTP_VERIFY_EMAIL", "20/hour"),
        "check_address": os.getenv("THROTTLE_CHECK_ADDRESS", "20/min"),
        "user": os.getenv("THROTTLE_USER", "1000/hour"),
        "anon": os.getenv("THROTTLE_ANON", "200/hour"),
    },
    # Set to the number of proxies (nginx = 1) in front of the server, so
    # that nobody can fake their IP address to get around the limits.
    "NUM_PROXIES": int(os.environ["NUM_PROXIES"]) if os.getenv("NUM_PROXIES") else None,
}

# JWT Configuration
SIMPLE_JWT = {
    "ACCESS_TOKEN_LIFETIME": timedelta(minutes=60),
    "REFRESH_TOKEN_LIFETIME": timedelta(days=7),
    "ROTATE_REFRESH_TOKENS": True,
    # A refresh token works once, and a password change ends every session.
    "BLACKLIST_AFTER_ROTATION": True,
    "CHECK_REVOKE_TOKEN": True,
    "AUTH_HEADER_TYPES": ("Bearer",),
}

# Internationalization
LANGUAGE_CODE = "en-us"

TIME_ZONE = "Asia/Kolkata"

USE_I18N = True

USE_TZ = True

# Static Files
STATIC_URL = "static/"
STATIC_ROOT = BASE_DIR / "staticfiles"

# Media Files
MEDIA_URL = "/media/"
MEDIA_ROOT = BASE_DIR / "media"

# Default Primary Key
DEFAULT_AUTO_FIELD = "django.db.models.BigAutoField"



# ==========================================================
# E-mail (OTP mails)
#
# OTP e-mails are only delivered when SMTP is set in .env. Without it
# the mail is printed in the server console and never reaches the
# inbox (this was why OTP mails were "not going").
#
# Gmail (needs 2-step verification + an App Password, see .env.example):
#   EMAIL_HOST=smtp.gmail.com
#   EMAIL_PORT=587
#   EMAIL_USE_TLS=True
#   EMAIL_HOST_USER=yourname@gmail.com
#   EMAIL_HOST_PASSWORD=abcdabcdabcdabcd   (16 letters, spaces allowed)
#   DEFAULT_FROM_EMAIL=Caretaker <yourname@gmail.com>
# Port 465 instead: EMAIL_PORT=465 EMAIL_USE_SSL=True EMAIL_USE_TLS=False
# Check with: python manage.py send_test_email you@example.com
# ==========================================================
EMAIL_HOST_USER = os.getenv("EMAIL_HOST_USER", "").strip()
# Google shows App Passwords as "abcd efgh ijkl mnop"; spaces are not part of it.
EMAIL_HOST_PASSWORD = os.getenv("EMAIL_HOST_PASSWORD", "").replace(" ", "").strip()
EMAIL_HOST = os.getenv("EMAIL_HOST", "").strip()
if not EMAIL_HOST and EMAIL_HOST_USER.lower().endswith(("@gmail.com", "@googlemail.com")):
    EMAIL_HOST = "smtp.gmail.com"
EMAIL_USE_SSL = os.getenv("EMAIL_USE_SSL", "False").lower() == "true"
EMAIL_USE_TLS = (not EMAIL_USE_SSL) and os.getenv("EMAIL_USE_TLS", "True").lower() == "true"
EMAIL_PORT = int(os.getenv("EMAIL_PORT", "465" if EMAIL_USE_SSL else "587"))
EMAIL_TIMEOUT = int(os.getenv("EMAIL_TIMEOUT", "20"))
if EMAIL_HOST:
    EMAIL_BACKEND = os.getenv("EMAIL_BACKEND", "django.core.mail.backends.smtp.EmailBackend")
else:
    EMAIL_BACKEND = os.getenv("EMAIL_BACKEND", "django.core.mail.backends.console.EmailBackend")
# Gmail and most SMTP servers only accept mail "from" the login address.
DEFAULT_FROM_EMAIL = os.getenv("DEFAULT_FROM_EMAIL", "").strip() or (
    f"Caretaker <{EMAIL_HOST_USER}>" if EMAIL_HOST_USER else "Caretaker <noreply@caretaker.com>")
SERVER_EMAIL = DEFAULT_FROM_EMAIL

# Log mail / push errors in the server console.
LOGGING = {
    "version": 1,
    "disable_existing_loggers": False,
    "handlers": {"console": {"class": "logging.StreamHandler"}},
    "loggers": {
        "apps": {"handlers": ["console"], "level": os.getenv("APP_LOG_LEVEL", "INFO")},
    },
}

# Razorpay (values come from .env)
RAZORPAY_KEY_ID = os.getenv("RAZORPAY_KEY_ID", "")
RAZORPAY_KEY_SECRET = os.getenv("RAZORPAY_KEY_SECRET", "")
RAZORPAY_WEBHOOK_SECRET = os.getenv("RAZORPAY_WEBHOOK_SECRET", "")
RAZORPAY_CURRENCY = "INR"
RAZORPAY_DISPLAY_NAME = os.getenv("RAZORPAY_DISPLAY_NAME", "Caretaker")
# RazorpayX (payouts to caretakers). The account number of your RazorpayX
# current account / virtual account. Leave empty to pay by UPI QR only.
RAZORPAYX_ACCOUNT_NUMBER = os.getenv("RAZORPAYX_ACCOUNT_NUMBER", "")

'rest_framework_simplejwt.token_blacklist',






















# Part of the care request amount that becomes the caretaker's payout
# when an assignment is completed (admin can change each payout).
CARETAKER_SHARE_PERCENT = int(os.getenv("CARETAKER_SHARE_PERCENT", "70"))

# Firebase push notifications (used by apps/notifications/push.py)
FIREBASE_CREDENTIALS_FILE = os.getenv(
    "FIREBASE_CREDENTIALS_FILE", str(BASE_DIR / "firebase-service-account.json")
)
FIREBASE_PROJECT_ID = os.getenv("FIREBASE_PROJECT_ID", "")

# In-app AI assistant. Works without any key (built-in help answers).
# Optional: AI_ASSISTANT_PROVIDER=anthropic + ANTHROPIC_API_KEY to let
# Claude write the answers (pip install anthropic).
AI_ASSISTANT_PROVIDER = os.getenv("AI_ASSISTANT_PROVIDER", "").strip()
AI_ASSISTANT_MODEL = os.getenv("AI_ASSISTANT_MODEL", "").strip()
ANTHROPIC_API_KEY = os.getenv("ANTHROPIC_API_KEY", "").strip()
