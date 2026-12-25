"""Checking an e-mail OTP with a limit on wrong guesses.

A 6-digit OTP can be guessed if the server lets anyone try forever, so
every check goes through check_otp(): it looks at the newest unused OTP
for the e-mail and purpose, counts wrong guesses, and throws the OTP away
after EmailOTP.MAX_ATTEMPTS of them."""
import hmac
import hashlib

from django.db import transaction
from django.db.models import F
from django.utils import timezone

from .models import EmailOTP

INVALID = "invalid"
EXPIRED = "expired"
TOO_MANY = "too_many"

MESSAGES = {
    INVALID: "Invalid OTP.",
    EXPIRED: "OTP has expired. Please request a new OTP.",
    TOO_MANY: "Too many wrong attempts. Please request a new OTP.",
}


def hash_otp(value):
    from django.conf import settings
    return hmac.new(
        settings.SECRET_KEY.encode(),
        str(value).encode(),
        hashlib.sha256,
    ).hexdigest()


def check_otp(email, purpose, otp, consume=True):
    """Returns (row, None) for a correct OTP, which is then marked used
    unless consume is False,
    or (None, reason) where reason is INVALID, EXPIRED or TOO_MANY."""
    email = str(email or "").strip()
    otp = str(otp or "").strip()
    with transaction.atomic():
        row = (EmailOTP.objects.select_for_update()
               .filter(email__iexact=email, purpose=purpose, is_verified=False)
               .order_by("-created_at").first())
        if row is None:
            return None, INVALID
        if row.attempts >= EmailOTP.MAX_ATTEMPTS:
            row.delete()
            return None, TOO_MANY
        if timezone.now() > row.expires_at:
            row.delete()
            return None, EXPIRED
        if not otp or not hmac.compare_digest(row.otp, hash_otp(otp)):
            EmailOTP.objects.filter(pk=row.pk).update(attempts=F("attempts") + 1)
            if row.attempts + 1 >= EmailOTP.MAX_ATTEMPTS:
                row.delete()
                return None, TOO_MANY
            return None, INVALID
        if consume:
            row.is_verified = True
            row.save(update_fields=["is_verified"])
        return row, None
