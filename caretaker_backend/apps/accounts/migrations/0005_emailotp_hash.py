import hashlib
import hmac

from django.conf import settings
from django.db import migrations, models


def hash_existing_otps(apps, schema_editor):
    EmailOTP = apps.get_model("accounts", "EmailOTP")
    for row in EmailOTP.objects.all().iterator():
        if len(row.otp) != 64:
            row.otp = hmac.new(
                settings.SECRET_KEY.encode(),
                row.otp.encode(),
                hashlib.sha256,
            ).hexdigest()
            row.save(update_fields=["otp"])


class Migration(migrations.Migration):
    dependencies = [
        ("accounts", "0004_emailotp_attempts"),
    ]

    operations = [
        migrations.AlterField(
            model_name="emailotp",
            name="otp",
            field=models.CharField(max_length=64),
        ),
        migrations.RunPython(hash_existing_otps, migrations.RunPython.noop),
    ]
