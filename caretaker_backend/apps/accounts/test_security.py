"""Sign-in, OTP, password reset and session rules."""
from datetime import timedelta
from unittest.mock import patch

from django.core.cache import cache
from django.test import TestCase
from django.utils import timezone
from rest_framework.test import APIClient

from apps.accounts.models import EmailOTP, User

PASSWORD = "Care-9912-pass"
NEW_PASSWORD = "Fresh-4471-pass"


class AccountTestCase(TestCase):
    def setUp(self):
        cache.clear()  # The rate limits count in the cache.
        self.addCleanup(cache.clear)
        self.user = self.make_user("owner@example.com")
        self.client = APIClient()

    def make_user(self, email, role="CUSTOMER"):
        return User.objects.create_user(
            email=email, password=PASSWORD, first_name="Test", last_name="User",
            phone=f"98{User.objects.count():08d}", role=role, is_verified=True)

    def make_otp(self, purpose, otp="482913", email="owner@example.com", minutes=5):
        return EmailOTP.objects.create(
            email=email, otp=otp, purpose=purpose,
            expires_at=timezone.now() + timedelta(minutes=minutes))

    def post(self, path, access=None, **data):
        headers = {"HTTP_AUTHORIZATION": f"Bearer {access}"} if access else {}
        return self.client.post(f"/api/accounts/{path}/", data, format="json", **headers)

    def login(self, password=PASSWORD):
        response = self.post("login", email=self.user.email, password=password)
        self.assertEqual(response.status_code, 200, response.data)
        return response.data["data"]["tokens"]


class OTPGuessingTests(AccountTestCase):
    def test_login_otp_works(self):
        self.make_otp("LOGIN")
        response = self.post("login/verify-otp", email=self.user.email, otp="482913")
        self.assertEqual(response.status_code, 200)
        self.assertIn("access", response.data["data"]["tokens"])
        again = self.post("login/verify-otp", email=self.user.email, otp="482913")
        self.assertEqual(again.status_code, 400)

    def test_login_otp_is_cancelled_after_5_wrong_codes(self):
        self.make_otp("LOGIN")
        for _ in range(4):
            wrong = self.post("login/verify-otp", email=self.user.email, otp="000000")
            self.assertEqual(wrong.data["message"], "Invalid or expired OTP.")
        fifth = self.post("login/verify-otp", email=self.user.email, otp="000000")
        self.assertIn("Too many wrong attempts", fifth.data["message"])
        right = self.post("login/verify-otp", email=self.user.email, otp="482913")
        self.assertEqual(right.status_code, 400)

    def test_right_code_after_4_wrong_ones(self):
        self.make_otp("LOGIN")
        for _ in range(4):
            self.post("login/verify-otp", email=self.user.email, otp="000000")
        right = self.post("login/verify-otp", email=self.user.email, otp="482913")
        self.assertEqual(right.status_code, 200)

    def test_code_in_other_letters_is_just_a_wrong_code(self):
        self.make_otp("LOGIN")
        response = self.post("login/verify-otp", email=self.user.email, otp="४८२९१३")
        self.assertEqual(response.status_code, 400)

    def test_email_that_is_not_text_is_refused(self):
        for email in (-5, True, ["a"], {"a": "b"}):
            response = self.post("verify-otp", email=email, otp="482913",
                                 purpose="PASSWORD_RESET")
            self.assertEqual(response.status_code, 400, email)

    def test_reset_otp_is_cancelled_after_5_wrong_codes(self):
        self.make_otp("PASSWORD_RESET")
        for _ in range(5):
            self.post("verify-otp", email=self.user.email, otp="000000",
                      purpose="PASSWORD_RESET")
        right = self.post("verify-otp", email=self.user.email, otp="482913",
                          purpose="PASSWORD_RESET")
        self.assertEqual(right.status_code, 400)

    def test_expired_otp(self):
        self.make_otp("PASSWORD_RESET", minutes=-1)
        response = self.post("verify-otp", email=self.user.email, otp="482913",
                             purpose="PASSWORD_RESET")
        self.assertEqual(response.status_code, 400)
        self.assertIn("expired", response.data["message"])

    def test_caretaker_registration_otp_is_cancelled_after_5_wrong_codes(self):
        admin = self.make_user("admin@example.com", role="CARETAKER_ADMIN")
        client = APIClient()
        client.force_authenticate(admin)
        url = "/api/caretakers/registration/verify-otp/"
        email = "new@example.com"
        self.make_otp("CARETAKER_REGISTRATION", email=email)
        self.assertEqual(client.post(
            url, {"email": email, "otp": "482913"}, format="json").status_code, 200)
        for _ in range(5):
            client.post(url, {"email": email, "otp": "000000"}, format="json")
        self.assertEqual(client.post(
            url, {"email": email, "otp": "482913"}, format="json").status_code, 400)


class PasswordResetTests(AccountTestCase):
    def verified_token(self):
        self.make_otp("PASSWORD_RESET")
        response = self.post("verify-otp", email=self.user.email, otp="482913",
                             purpose="PASSWORD_RESET")
        self.assertEqual(response.status_code, 200)
        return response.data["data"]["reset_token"]

    def reset(self, **extra):
        return self.post("reset-password", **{
            "email": self.user.email, "new_password": NEW_PASSWORD,
            "confirm_password": NEW_PASSWORD, **extra})

    def test_reset_with_the_token(self):
        self.assertEqual(self.reset(reset_token=self.verified_token()).status_code, 200)
        self.login(NEW_PASSWORD)

    def test_nobody_else_can_reset_after_the_owner_verified(self):
        self.verified_token()
        for extra in ({}, {"reset_token": ""}, {"reset_token": "made-up"},
                      {"reset_token": ["x"]}):
            self.assertEqual(self.reset(**extra).status_code, 400, extra)
        self.login(PASSWORD)

    def test_token_works_once(self):
        token = self.verified_token()
        self.assertEqual(self.reset(reset_token=token).status_code, 200)
        self.assertEqual(self.reset(reset_token=token).status_code, 400)

    def test_token_is_only_for_its_own_account(self):
        token = self.verified_token()
        self.make_user("other@example.com")
        self.assertEqual(self.reset(
            reset_token=token, email="other@example.com").status_code, 400)

    def test_weak_password_keeps_the_token_valid(self):
        token = self.verified_token()
        self.assertEqual(self.reset(reset_token=token, new_password="12345678",
                                    confirm_password="12345678").status_code, 400)
        self.assertEqual(self.reset(reset_token=token).status_code, 200)

    def test_email_verification_gives_no_reset_token(self):
        self.make_otp("EMAIL_VERIFICATION")
        response = self.post("verify-otp", email=self.user.email, otp="482913",
                             purpose="EMAIL_VERIFICATION")
        self.assertEqual(response.status_code, 200)
        self.assertNotIn("reset_token", response.data["data"])


class SessionTests(AccountTestCase):
    def profile(self, tokens):
        return self.client.post("/api/accounts/profile/", HTTP_AUTHORIZATION=(
            f"Bearer {tokens['access']}")).status_code

    def refresh(self, tokens):
        return self.post("token/refresh", refresh=tokens["refresh"])

    def test_password_change_signs_out_the_other_device(self):
        phone, laptop = self.login(), self.login()
        response = self.post(
            "change-password", access=phone["access"], old_password=PASSWORD,
            new_password=NEW_PASSWORD, confirm_password=NEW_PASSWORD)
        self.assertEqual(response.status_code, 200)
        self.assertEqual(self.profile(laptop), 401)
        self.assertEqual(self.refresh(laptop).status_code, 401)
        # The device that changed the password goes on with its new tokens.
        fresh = response.data["data"]["tokens"]
        self.assertEqual(self.profile(fresh), 200)
        self.assertEqual(self.refresh(fresh).status_code, 200)

    def test_refresh_token_works_once(self):
        tokens = self.login()
        first = self.refresh(tokens)
        self.assertEqual(first.status_code, 200)
        self.assertEqual(self.profile(first.data), 200)
        self.assertEqual(self.refresh(tokens).status_code, 401)
        self.assertEqual(self.refresh(first.data).status_code, 200)

    def test_logout(self):
        tokens = self.login()
        self.assertEqual(self.post("logout", refresh=tokens["refresh"]).status_code, 200)
        self.assertEqual(self.refresh(tokens).status_code, 401)
        # Again, or with nonsense, is not an error for the app.
        self.assertEqual(self.post("logout", refresh=tokens["refresh"]).status_code, 200)
        self.assertEqual(self.post("logout", refresh="nonsense").status_code, 200)
        self.assertEqual(self.post("logout").status_code, 400)

    def test_deleted_user_cannot_refresh(self):
        tokens = self.login()
        self.user.delete()
        self.assertEqual(self.refresh(tokens).status_code, 401)


class RateLimitTests(AccountTestCase):
    def test_wrong_passwords_are_limited_per_account(self):
        codes = [self.post("login", email=self.user.email, password="wrong").status_code
                 for _ in range(11)]
        self.assertEqual(codes, [401] * 10 + [429])
        self.make_user("other@example.com")
        other = self.post("login", email="other@example.com", password=PASSWORD)
        self.assertEqual(other.status_code, 200)

    def test_otp_mails_are_limited_per_address(self):
        with patch("apps.accounts.views.send_otp_email", return_value=(True, None)) as send:
            codes = [self.post("login/send-otp", email=self.user.email).status_code
                     for _ in range(6)]
        self.assertEqual(codes, [200] * 5 + [429])
        self.assertEqual(send.call_count, 5)
