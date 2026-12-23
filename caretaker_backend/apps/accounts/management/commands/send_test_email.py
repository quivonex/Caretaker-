"""python manage.py send_test_email you@example.com

Sends one test OTP mail with the SMTP settings from .env and prints
the exact error when it fails (wrong App Password, blocked port...)."""
from django.conf import settings
from django.core.management.base import BaseCommand

from apps.accounts.emails import email_is_configured, send_otp_email


class Command(BaseCommand):
    help = "Send a test OTP e-mail to check the SMTP settings."

    def add_arguments(self, parser):
        parser.add_argument("to")

    def handle(self, *args, **options):
        self.stdout.write(f"EMAIL_BACKEND = {settings.EMAIL_BACKEND}")
        self.stdout.write(f"EMAIL_HOST    = {settings.EMAIL_HOST or '(not set)'}")
        self.stdout.write(f"EMAIL_PORT    = {settings.EMAIL_PORT}  TLS={settings.EMAIL_USE_TLS}"
                          f"  SSL={settings.EMAIL_USE_SSL}")
        self.stdout.write(f"EMAIL_HOST_USER = {settings.EMAIL_HOST_USER or '(not set)'}")
        self.stdout.write(f"EMAIL_HOST_PASSWORD set = {bool(settings.EMAIL_HOST_PASSWORD)}")
        self.stdout.write(f"DEFAULT_FROM_EMAIL = {settings.DEFAULT_FROM_EMAIL}")
        if not email_is_configured():
            self.stdout.write(self.style.WARNING(
                "SMTP is not configured: the mail is printed below, not delivered. "
                "Add EMAIL_HOST_USER / EMAIL_HOST_PASSWORD to .env (see .env.example)."))
        ok, error = send_otp_email(options["to"], "123456", "Caretaker - test e-mail",
                                   "This is a test OTP e-mail from the Caretaker server.")
        if ok:
            self.stdout.write(self.style.SUCCESS(f"Sent to {options['to']}."))
        else:
            self.stdout.write(self.style.ERROR(f"Failed: {error}"))
            if "Authentication" in error or "535" in error:
                self.stdout.write("Gmail: use a 16-letter App Password "
                                  "(myaccount.google.com/apppasswords), not your normal password.")
