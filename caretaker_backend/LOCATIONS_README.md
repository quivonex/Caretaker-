# All-India locations: install, load and test

Unzip this into your `caretaker_backend` folder (the one with `manage.py`)
and let it replace the files. It changes only these files:

    apps/locations/models.py                         Village gets post office fields, taluka optional
    apps/locations/migrations/0002_village_post_office_fields.py
    apps/locations/management/commands/import_locations.py   the loader
    apps/locations/serializers.py, views.py, urls.py, admin.py, tests.py
    apps/caretakers/serializers.py, apps/administrators/serializers.py
                                                     village checks work for villages with no taluka

The CSV stays where it is: `data/location_pincodes.csv`.

## Commands (PowerShell, in D:\backend\caretaker\caretaker\caretaker_backend with venv active)

```powershell
# 1. Back up the database first (the import empties the 4 location tables)
mysqldump -u root -p caretaker_db > backup_before_locations.sql

# 2. Apply the new migration
python manage.py migrate locations

# 3. Check the CSV without changing anything
python manage.py import_locations --dry-run

# 4. Clear and load everything (about 30-60 seconds)
python manage.py import_locations

# 5. Run the tests
python manage.py test apps.locations
```

Use your own database name and user in step 1 (see `DB_NAME` / `DB_USER` in `.env`).

## What step 4 does

1. Empties `location_states`, `location_districts`, `location_talukas`, `location_villages`.
2. Inserts the CSV with new ids starting at 1:
   36 states, 754 districts, 9,539 talukas, 165,530 villages.
   The CSV's own ids are kept in `external_id`.
3. Caretaker profiles and admin region assignments that pointed at old
   locations are re-linked to the new rows by name. It prints how many
   were re-linked. Anything not found is set empty (or, for an admin
   region whose state no longer exists, deleted); the output says so.
4. 97 CSV rows that have no state and no district are skipped and written
   to `data/location_pincodes_skipped.csv`.

Running it again is safe: it clears and loads again from id 1.

Expected output ends like:

    Done in 35s: 36 states, 754 districts, 9539 talukas, 165530 villages.
    97 rows without state/district were skipped: ...\data\location_pincodes_skipped.csv

## Check it worked

```powershell
python manage.py shell -c "from apps.locations.models import *; print(LocationState.objects.count(), District.objects.count(), Taluka.objects.count(), Village.objects.count(), Village.objects.filter(taluka__isnull=True).count())"
```

Should print `36 754 9539 165530 4751`.

Or in the Django admin (`/admin/`): Locations > Villages, search a pincode.

## API changes

- `POST /api/locations/pincode/lookup/` `{"pincode": "412105"}`
  returns state, district, talukas and every village with that pincode.
- `POST /api/locations/village/list/` now accepts `taluka_id`, `district_id`,
  `no_taluka: true`, `pincode`, `search`, `limit` (default 500, max 2000)
  and `offset`, and returns `count`. Without filters it returns the first
  500 villages, not all 165,530.
- Village responses add `district`, `taluka_name` (null when no taluka),
  `office_name`, `office_type`, `office_type_label`, `is_delivery`,
  `head_office`, `division`, `region`, `circle`, `latitude`, `longitude`,
  `external_id` and `label` ("Pimpri (412303)").
- Creating a village: send `district` (or just `taluka`, and the district
  is filled in). The same name + pincode can't be added twice in one taluka.
