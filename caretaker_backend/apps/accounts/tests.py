from datetime import timedelta

from django.core.cache import cache
from unittest.mock import patch

from django.test import TestCase
from django.utils import timezone
from rest_framework.test import APIClient
from rest_framework.throttling import ScopedRateThrottle

from .models import EmailOTP, User
from .otp import EXPIRED, INVALID, TOO_MANY, check_otp

LOGIN = EmailOTP.Purpose.LOGIN


def make_otp(email, otp="123456", purpose=LOGIN, minutes=5):
    return EmailOTP.objects.create(
        email=email, otp=otp, purpose=purpose,
        expires_at=timezone.now() + timedelta(minutes=minutes))


class CheckOTPTests(TestCase):
    email = "a@example.com"

    def test_correct_otp_is_accepted_once(self):
        make_otp(self.email)
        row, reason = check_otp(self.email, LOGIN, "123456")
        self.assertIsNotNone(row)
        self.assertIsNone(reason)
        self.assertEqual(check_otp(self.email, LOGIN, "123456"), (None, INVALID))

    def test_check_without_consuming(self):
        make_otp(self.email)
        row, _ = check_otp(self.email, LOGIN, "123456", consume=False)
        self.assertIsNotNone(row)
        row, _ = check_otp(self.email, LOGIN, "123456")
        self.assertIsNotNone(row)

    def test_expired_otp_is_rejected(self):
        make_otp(self.email, minutes=-1)
        self.assertEqual(check_otp(self.email, LOGIN, "123456"), (None, EXPIRED))

    def test_wrong_guesses_are_counted_and_otp_dies(self):
        make_otp(self.email)
        for _ in range(EmailOTP.MAX_ATTEMPTS - 1):
            self.assertEqual(check_otp(self.email, LOGIN, "000000"), (None, INVALID))
        self.assertEqual(check_otp(self.email, LOGIN, "000000"), (None, TOO_MANY))
        # Even the right code no longer works.
        self.assertEqual(check_otp(self.email, LOGIN, "123456"), (None, INVALID))
        self.assertFalse(EmailOTP.objects.filter(email=self.email).exists())


class LoginOTPEndpointTests(TestCase):
    def setUp(self):
        cache.clear()
        self.client = APIClient()
        self.user = User.objects.create_user(email="c@example.com", password="x-Pass-1234")

    def test_login_with_right_otp(self):
        make_otp(self.user.email)
        res = self.client.post("/api/accounts/login/verify-otp/",
                               {"email": self.user.email, "otp": "123456"}, format="json")
        self.assertEqual(res.status_code, 200)
        self.assertIn("access", res.json()["data"]["tokens"])

    def test_brute_force_is_stopped(self):
        make_otp(self.user.email)
        for _ in range(EmailOTP.MAX_ATTEMPTS):
            self.client.post("/api/accounts/login/verify-otp/",
                             {"email": self.user.email, "otp": "000000"}, format="json")
        res = self.client.post("/api/accounts/login/verify-otp/",
                               {"email": self.user.email, "otp": "123456"}, format="json")
        self.assertEqual(res.status_code, 400)

    @patch.object(ScopedRateThrottle, "THROTTLE_RATES",
                  {"auth": "100/min", "otp_send": "100/min", "otp_verify": "3/min"})
    def test_verify_endpoint_is_rate_limited(self):
        codes = [self.client.post("/api/accounts/login/verify-otp/",
                                  {"email": self.user.email, "otp": "000000"},
                                  format="json").status_code for _ in range(4)]
        self.assertEqual(codes[-1], 429)
