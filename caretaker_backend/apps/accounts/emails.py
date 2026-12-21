# ==========================================================
# OTP e-mail helper used by every OTP API (sign-up / verify,
# password reset, login with OTP, caretaker registration).
#
# send_otp_email() returns (ok, error_message). Errors are logged
# with the real SMTP reason so a wrong password / blocked port is
# visible in the server console.
# ==========================================================
import logging

from django.conf import settings
from django.core.mail import EmailMultiAlternatives

logger = logging.getLogger(__name__)

CONSOLE_BACKEND = "django.core.mail.backends.console.EmailBackend"


def email_is_configured():
    return settings.EMAIL_BACKEND != CONSOLE_BACKEND


def _html(otp, intro, minutes):
    return f"""
<div style="font-family:Arial,sans-serif;max-width:420px;margin:auto;padding:24px;
            border:1px solid #e3e8ef;border-radius:12px">
  <h2 style="color:#0f766e;margin:0 0 12px">Caretaker</h2>
  <p style="color:#334155">{intro}</p>
  <p style="font-size:32px;letter-spacing:8px;font-weight:bold;color:#0f172a;
            background:#f1f5f9;border-radius:8px;padding:12px;text-align:center">{otp}</p>
  <p style="color:#64748b;font-size:13px">This OTP is valid for {minutes} minutes.
     Do not share it with anyone.</p>
</div>"""


def send_otp_email(email, otp, subject, intro, minutes=5):
    """Sends the OTP mail. Returns (ok, error_text)."""
    text = f"{intro}\n\nYour OTP is {otp}.\nIt is valid for {minutes} minutes.\n" \
           "Do not share this OTP with anyone."
    if not email_is_configured():
        logger.warning(
            "SMTP is not configured (EMAIL_HOST / EMAIL_HOST_USER missing in .env): "
            "the OTP mail to %s is only printed in this console, it is NOT delivered.",
            email,
        )
    try:
        msg = EmailMultiAlternatives(
            subject=subject, body=text,
            from_email=settings.DEFAULT_FROM_EMAIL, to=[email],
        )
        msg.attach_alternative(_html(otp, intro, minutes), "text/html")
        msg.send(fail_silently=False)
        return True, ""
    except Exception as exc:  # SMTP auth / connection errors
        logger.exception("Sending OTP mail to %s failed", email)
        return False, f"{type(exc).__name__}: {exc}"


def failure_message(error):
    """User-facing text; adds the SMTP reason in DEBUG mode only."""
    text = "Unable to send OTP e-mail. Please try again later."
    if settings.DEBUG and error:
        text += f" ({error})"
    return text
