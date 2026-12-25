"""Rate limits for sign-in and OTP requests (HTTP 429 when exceeded).

Most limits are per e-mail address, so many people behind one mobile or
office network do not block each other. The per-IP limits are wider and
stop one device from trying many addresses. The rates are in settings.py
(DEFAULT_THROTTLE_RATES) and can be changed in .env.

The counters are kept in Django's cache. The default cache is separate in
every server process; use a shared one (Redis, database) with several.
The limit of 5 wrong guesses per OTP is in the database and is always exact."""
import hashlib

from rest_framework.throttling import SimpleRateThrottle


class IPThrottle(SimpleRateThrottle):
    def get_cache_key(self, request, view):
        return self.cache_format % {
            "scope": self.scope, "ident": self.get_ident(request)}


class EmailThrottle(SimpleRateThrottle):
    def get_cache_key(self, request, view):
        data = request.data if hasattr(request.data, "get") else {}
        email = str(data.get("email") or "").strip().lower()
        if not email:
            return None
        # Hashed: any text can arrive here, and a cache key must be short.
        ident = hashlib.sha256(email.encode()).hexdigest()
        return self.cache_format % {"scope": self.scope, "ident": ident}


class AuthIPThrottle(IPThrottle):
    scope = "auth_ip"


class LoginEmailThrottle(EmailThrottle):
    scope = "login_email"


class CheckAddressThrottle(SimpleRateThrottle):
    scope = "check_address"

    def get_cache_key(self, request, view):
        data = request.data if hasattr(request.data, "get") else {}
        value = str(data.get("email") or data.get("phone") or "").strip().lower()
        if not value:
            return None
        ident = hashlib.sha256(value.encode()).hexdigest()
        return self.cache_format % {"scope": self.scope, "ident": ident}


class OTPSendIPThrottle(IPThrottle):
    scope = "otp_send_ip"


class OTPSendEmailThrottle(EmailThrottle):
    scope = "otp_send_email"


class OTPVerifyIPThrottle(IPThrottle):
    scope = "otp_verify_ip"


class OTPVerifyEmailThrottle(EmailThrottle):
    scope = "otp_verify_email"
