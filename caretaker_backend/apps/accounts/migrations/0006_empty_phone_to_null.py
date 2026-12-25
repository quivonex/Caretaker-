from django.db import migrations


def empty_phone_to_null(apps, schema_editor):
    User = apps.get_model("accounts", "User")
    User.objects.filter(phone="").update(phone=None)


class Migration(migrations.Migration):
    dependencies = [
        ("accounts", "0005_emailotp_hash"),
    ]

    operations = [
        migrations.RunPython(empty_phone_to_null, migrations.RunPython.noop),
    ]
