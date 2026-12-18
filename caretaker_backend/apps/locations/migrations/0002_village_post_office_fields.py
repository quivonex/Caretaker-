# Location master filled from data/location_pincodes.csv:
# - external_id (the CSV id) on State, District, Taluka and Village
# - Village gets its district (taluka becomes optional) and the
#   post office details of the CSV row
from django.db import migrations, models
import django.db.models.deletion


def fill_village_district(apps, schema_editor):
    Village = apps.get_model("locations", "Village")
    for village in Village.objects.select_related("taluka").filter(district__isnull=True):
        village.district_id = village.taluka.district_id
        village.save(update_fields=["district"])


class Migration(migrations.Migration):

    dependencies = [
        ("locations", "0001_initial"),
    ]

    operations = [
        migrations.RemoveConstraint(
            model_name="village",
            name="unique_village_per_taluka",
        ),
        migrations.AddField(
            model_name="locationstate",
            name="external_id",
            field=models.PositiveIntegerField(blank=True, null=True, unique=True),
        ),
        migrations.AddField(
            model_name="district",
            name="external_id",
            field=models.PositiveIntegerField(blank=True, null=True, unique=True),
        ),
        migrations.AddField(
            model_name="taluka",
            name="external_id",
            field=models.PositiveIntegerField(blank=True, null=True, unique=True),
        ),
        migrations.AddField(
            model_name="village",
            name="external_id",
            field=models.PositiveIntegerField(blank=True, null=True, unique=True),
        ),
        # Added as optional, filled from the taluka, then made required.
        migrations.AddField(
            model_name="village",
            name="district",
            field=models.ForeignKey(
                null=True, on_delete=django.db.models.deletion.PROTECT,
                related_name="villages", to="locations.district"),
        ),
        migrations.RunPython(fill_village_district, migrations.RunPython.noop),
        migrations.AlterField(
            model_name="village",
            name="district",
            field=models.ForeignKey(
                on_delete=django.db.models.deletion.PROTECT,
                related_name="villages", to="locations.district"),
        ),
        migrations.AlterField(
            model_name="village",
            name="taluka",
            field=models.ForeignKey(
                blank=True, null=True, on_delete=django.db.models.deletion.PROTECT,
                related_name="villages", to="locations.taluka"),
        ),
        migrations.AlterField(
            model_name="village",
            name="pincode",
            field=models.CharField(blank=True, db_index=True, max_length=6),
        ),
        migrations.AddField(
            model_name="village",
            name="office_name",
            field=models.CharField(blank=True, max_length=100),
        ),
        migrations.AddField(
            model_name="village",
            name="office_type",
            field=models.CharField(
                blank=True, max_length=2,
                choices=[("HO", "Head office"), ("PO", "Sub office"), ("BO", "Branch office")]),
        ),
        migrations.AddField(
            model_name="village",
            name="is_delivery",
            field=models.BooleanField(default=True),
        ),
        migrations.AddField(
            model_name="village",
            name="head_office",
            field=models.CharField(blank=True, max_length=100),
        ),
        migrations.AddField(
            model_name="village",
            name="division",
            field=models.CharField(blank=True, max_length=100),
        ),
        migrations.AddField(
            model_name="village",
            name="region",
            field=models.CharField(blank=True, max_length=100),
        ),
        migrations.AddField(
            model_name="village",
            name="circle",
            field=models.CharField(blank=True, max_length=100),
        ),
        migrations.AddField(
            model_name="village",
            name="latitude",
            field=models.DecimalField(blank=True, decimal_places=6, max_digits=9, null=True),
        ),
        migrations.AddField(
            model_name="village",
            name="longitude",
            field=models.DecimalField(blank=True, decimal_places=6, max_digits=9, null=True),
        ),
        migrations.AlterModelOptions(
            name="village",
            options={"ordering": ["name", "pincode"]},
        ),
        migrations.AddIndex(
            model_name="village",
            index=models.Index(fields=["taluka", "name"], name="location_vi_taluka__eb7c57_idx"),
        ),
        migrations.AddIndex(
            model_name="village",
            index=models.Index(fields=["district", "name"], name="location_vi_distric_6c1e4f_idx"),
        ),
    ]
