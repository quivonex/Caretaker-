from django.db import models
from django.conf import settings


class CaretakerPerformance(models.Model):

    PERFORMANCE_STATUS = [
        ("EXCELLENT", "Excellent"),
        ("GOOD", "Good"),
        ("AVERAGE", "Average"),
        ("POOR", "Poor"),
    ]

    caretaker = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.PROTECT,
        related_name="performance_records",
        limit_choices_to={"role": "CARETAKER"}
    )

    period_start = models.DateField()
    period_end = models.DateField()

    total_assignments = models.PositiveIntegerField(default=0)
    completed_assignments = models.PositiveIntegerField(default=0)
    cancelled_assignments = models.PositiveIntegerField(default=0)

    total_attendance_days = models.PositiveIntegerField(default=0)
    total_working_hours = models.DecimalField(
        max_digits=10,
        decimal_places=2,
        default=0
    )

    average_rating = models.DecimalField(
        max_digits=3,
        decimal_places=2,
        default=0
    )

    total_ratings = models.PositiveIntegerField(default=0)

    performance_score = models.DecimalField(
        max_digits=5,
        decimal_places=2,
        default=0
    )

    performance_status = models.CharField(
        max_length=20,
        choices=PERFORMANCE_STATUS,
        default="AVERAGE"
    )

    strengths = models.TextField(blank=True, null=True)
    improvement_areas = models.TextField(blank=True, null=True)
    admin_remarks = models.TextField(blank=True, null=True)

    generated_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="generated_performance_reports"
    )

    is_active = models.BooleanField(default=True)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "caretaker_performance"
        ordering = ["-period_end"]
        constraints = [
            models.UniqueConstraint(
                fields=["caretaker", "period_start", "period_end"],
                name="unique_caretaker_performance_period"
            )
        ]

    def __str__(self):
        return f"{self.caretaker.email} - {self.period_start} to {self.period_end}"