from django.db import models
from django.conf import settings


class Rating(models.Model):

    RATING_CHOICES = [
        (1, "1 Star"),
        (2, "2 Stars"),
        (3, "3 Stars"),
        (4, "4 Stars"),
        (5, "5 Stars"),
    ]

    assignment = models.OneToOneField(
        "assignments.Assignment",
        on_delete=models.PROTECT,
        related_name="rating"
    )

    customer = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.PROTECT,
        related_name="given_ratings",
        limit_choices_to={"role": "CUSTOMER"}
    )

    caretaker = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.PROTECT,
        related_name="received_ratings",
        limit_choices_to={"role": "CARETAKER"}
    )

    rating = models.PositiveSmallIntegerField(
        choices=RATING_CHOICES
    )

    review = models.TextField(blank=True, null=True)

    is_approved = models.BooleanField(default=False)

    admin_response = models.TextField(blank=True, null=True)

    moderated_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="moderated_ratings"
    )

    moderated_at = models.DateTimeField(null=True, blank=True)

    is_active = models.BooleanField(default=True)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "ratings"
        ordering = ["-created_at"]

    def __str__(self):
        return f"Rating {self.rating}/5 - {self.caretaker.email}"