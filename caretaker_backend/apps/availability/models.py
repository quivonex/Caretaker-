
from django.db import models
from django.conf import settings


class CaretakerAvailability(models.Model):

    DAY_CHOICES = [
        ("MONDAY", "Monday"),
        ("TUESDAY", "Tuesday"),
        ("WEDNESDAY", "Wednesday"),
        ("THURSDAY", "Thursday"),
        ("FRIDAY", "Friday"),
        ("SATURDAY", "Saturday"),
        ("SUNDAY", "Sunday"),
    ]

    caretaker = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.PROTECT,
        related_name="availability_slots",
        limit_choices_to={"role": "CARETAKER"}
    )

    day = models.CharField(
        max_length=15,
        choices=DAY_CHOICES
    )

    # The date of this slot. Empty for old weekly slots ("every Monday").
    slot_date = models.DateField(null=True, blank=True)

    start_time = models.TimeField()
    end_time = models.TimeField()

    is_available = models.BooleanField(default=True)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "caretaker_availabilities"
        ordering = ["slot_date", "day", "start_time"]
        unique_together = ("caretaker", "slot_date", "day", "start_time", "end_time")

    def __str__(self):
        return f"{self.caretaker.email} - {self.day}"
