
from django.core.exceptions import ValidationError
from django.db import IntegrityError, models
from django.contrib.auth.models import AbstractUser, BaseUserManager


class UserManager(BaseUserManager):

    def create_user(self, email, password=None, **extra_fields):

        if not email:
            raise ValueError("Email is required")

        email = self.normalize_email(email)

        user = self.model(
            email=email,
            **extra_fields
        )

        user.set_password(password)
        try:
            user.save(using=self._db)
        except IntegrityError as exc:
            raise ValidationError(
                "Email or phone is already registered.") from exc

        return user

    def create_superuser(self, email, password=None, **extra_fields):

        extra_fields.setdefault("is_staff", True)
        extra_fields.setdefault("is_superuser", True)
        extra_fields.setdefault("is_active", True)
        extra_fields.setdefault("role", "SUPER_ADMIN")

        if extra_fields.get("is_staff") is not True:
            raise ValueError("Superuser must have is_staff=True")

        if extra_fields.get("is_superuser") is not True:
            raise ValueError("Superuser must have is_superuser=True")

        return self.create_user(email, password, **extra_fields)


class User(AbstractUser):

    class Roles(models.TextChoices):
        SUPER_ADMIN = "SUPER_ADMIN", "Super Admin"
        CARETAKER_ADMIN = "CARETAKER_ADMIN", "Caretaker Admin"
        CUSTOMER = "CUSTOMER", "Customer"
        CARETAKER = "CARETAKER", "Caretaker"

    username = None

    email = models.EmailField(
        unique=True,
        max_length=255
    )

    phone = models.CharField(
        max_length=15,
        unique=True,
        null=True,
        blank=True
    )

    role = models.CharField(
        max_length=30,
        choices=Roles.choices,
        default=Roles.CUSTOMER
    )

    is_verified = models.BooleanField(default=False)

    created_at = models.DateTimeField(auto_now_add=True)

    updated_at = models.DateTimeField(auto_now=True)

    USERNAME_FIELD = "email"

    REQUIRED_FIELDS = []

    objects = UserManager()

    class Meta:
        db_table = "users"
        ordering = ["-date_joined"]

    def __str__(self):
        return f"{self.email} ({self.role})"



# ==========================================================
# MODEL NAME: Email OTP
# USED BY: CUSTOMER APP, CARETAKER APP, ADMIN PANELS
# PURPOSE: Email verification and password reset OTP
# ==========================================================

class EmailOTP(models.Model):

    class Purpose(models.TextChoices):
        EMAIL_VERIFICATION = "EMAIL_VERIFICATION", "Email Verification"
        PASSWORD_RESET = "PASSWORD_RESET", "Password Reset"
        CARETAKER_REGISTRATION = "CARETAKER_REGISTRATION", "Caretaker Registration"
        LOGIN = "LOGIN", "Login"

    email = models.EmailField(db_index=True)

    otp = models.CharField(max_length=64)

    purpose = models.CharField(
        max_length=30,
        choices=Purpose.choices
    )

    created_at = models.DateTimeField(auto_now_add=True)

    expires_at = models.DateTimeField()

    is_verified = models.BooleanField(default=False)

    # Wrong guesses; the OTP is thrown away after MAX_ATTEMPTS (see otp.py).
    MAX_ATTEMPTS = 5
    attempts = models.PositiveSmallIntegerField(default=0)

    class Meta:
        db_table = "email_otps"
        ordering = ["-created_at"]

    def __str__(self):
        return f"{self.email} - {self.purpose}"

    def save(self, *args, **kwargs):
        if self.otp and len(self.otp) != 64:
            from .otp import hash_otp
            self.otp = hash_otp(self.otp)
        super().save(*args, **kwargs)
    
    
    