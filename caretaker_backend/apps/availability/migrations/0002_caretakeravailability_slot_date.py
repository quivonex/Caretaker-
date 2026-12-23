from django.conf import settings
from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        migrations.swappable_dependency(settings.AUTH_USER_MODEL),
        ("availability", "0001_initial"),
    ]

    operations = [
        migrations.AddField(
            model_name="caretakeravailability",
            name="slot_date",
            field=models.DateField(blank=True, null=True),
        ),
        migrations.AlterModelOptions(
            name="caretakeravailability",
            options={"ordering": ["slot_date", "day", "start_time"]},
        ),
        migrations.AlterUniqueTogether(
            name="caretakeravailability",
            unique_together={("caretaker", "slot_date", "day", "start_time", "end_time")},
        ),
    ]
