from datetime import timedelta
from io import BytesIO
from urllib.parse import urlparse

from django.core.files.uploadedfile import SimpleUploadedFile
from django.contrib import admin
from django.test import TestCase, override_settings
from django.utils import timezone
from PIL import Image
from rest_framework.test import APIClient

from apps.accounts.models import EmailOTP, User
from apps.accounts.otp import check_otp
from apps.accounts.phones import normalize_phone
from apps.accounts.serializers import CustomerRegistrationSerializer
from apps.common.media import media_token
from apps.common.uploads import UploadValidationError, validate_upload
from apps.documents.models import Document
from apps.documents.serializers import DocumentSerializer
from apps.accounts.admin import CustomUserAdmin
from apps.administrators.models import AdministratorProfile


class Group4SafetyTests(TestCase):
    def setUp(self):
        self.user = User.objects.create_user(
            email="group4@example.com", password="StrongPass!923",
            role="CUSTOMER", first_name="Group")

    def test_phone_normalization_and_registration_first_name(self):
        self.assertEqual(normalize_phone("+91 98765 43210"), "9876543210")
        self.assertEqual(normalize_phone("09876543210"), "9876543210")
        with self.assertRaises(ValueError):
            normalize_phone("1234567890")
        serializer = CustomerRegistrationSerializer(data={
            "email": "new@example.com", "password": "StrongPass!923",
            "confirm_password": "StrongPass!923", "phone": "",
        })
        self.assertFalse(serializer.is_valid())
        self.assertIn("first_name", serializer.errors)

    def test_otp_is_saved_as_keyed_hash(self):
        row = EmailOTP.objects.create(
            email=self.user.email, otp="482913",
            purpose=EmailOTP.Purpose.LOGIN,
            expires_at=timezone.now() + timedelta(minutes=5))
        self.assertNotEqual(row.otp, "482913")
        self.assertEqual(len(row.otp), 64)
        checked, reason = check_otp(
            self.user.email, EmailOTP.Purpose.LOGIN, "482913")
        self.assertIsNotNone(checked)
        self.assertIsNone(reason)

    def test_upload_validation_checks_extension_and_content(self):
        valid = SimpleUploadedFile("id.pdf", b"%PDF-1.4 test")
        self.assertIs(validate_upload(valid, "document"), valid)
        bad = SimpleUploadedFile("bad.jpg", b"not an image")
        with self.assertRaises(UploadValidationError):
            validate_upload(bad, "photo")

    def test_document_serializer_signs_media_url(self):
        document = Document.objects.create(
            user=self.user, uploaded_by=self.user,
            document_type="OTHER", title="ID",
            document_file=SimpleUploadedFile("id.pdf", b"%PDF-1.4 test"))
        data = DocumentSerializer(document).data
        self.assertIn("token=", data["document_file"])
        token = data["document_file"].split("token=", 1)[1]
        path = urlparse(data["document_file"]).path
        self.assertTrue(media_token(document.document_file.name))
        self.assertEqual(path, f"/media/{document.document_file.name}")
        self.assertTrue(token)
        response = APIClient().get(f"{path}?token={token}")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response["X-Content-Type-Options"], "nosniff")

    def test_document_photo_removes_exif(self):
        image = Image.new("RGB", (2, 2), "red")
        exif = Image.Exif()
        exif[0x0131] = "private camera"
        output = BytesIO()
        image.save(output, format="JPEG", exif=exif)
        document = Document.objects.create(
            user=self.user, uploaded_by=self.user,
            document_type="OTHER", title="Photo",
            document_file=SimpleUploadedFile(
                "photo.jpg", output.getvalue(), content_type="image/jpeg"))
        document.document_file.open("rb")
        with Image.open(document.document_file) as saved:
            self.assertFalse(saved.getexif())

    def test_missing_device_token_returns_400(self):
        client = APIClient()
        client.force_authenticate(self.user)
        response = client.post("/api/notifications/device/unregister/", {},
                               format="json")
        self.assertEqual(response.status_code, 400)

    def test_django_admin_creates_caretaker_admin_profile(self):
        user = User.objects.create_user(
            email="admin-form@example.com", password="StrongPass!923",
            role="CARETAKER_ADMIN")
        CustomUserAdmin(User, admin.site).save_model(
            None, user, None, change=False)
        self.assertTrue(AdministratorProfile.objects.filter(user=user).exists())
