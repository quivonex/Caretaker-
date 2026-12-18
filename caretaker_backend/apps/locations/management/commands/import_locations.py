"""Fill State > District > Taluka > Village from the India Post CSV.

    python manage.py import_locations            # clear and load
    python manage.py import_locations --dry-run  # only read and count
    python manage.py import_locations --file other.csv

The four location tables are emptied first and the new rows get ids
1, 2, 3 ... in CSV order. The CSV's own ids are kept in external_id.

Other tables that point at a location (caretaker profiles, admin
region assignments) are re-linked by name to the new rows, so they
keep their state / district / taluka / village. Anything that can't
be matched is set to empty, or the row is deleted when the field is
required; the command lists those.

CSV rows with no state or district can't become villages (a village
needs a district); they are written to a *_skipped.csv report.
"""
import csv
import time
from collections import Counter, OrderedDict
from decimal import Decimal, InvalidOperation
from pathlib import Path

from django.conf import settings
from django.core.management.base import BaseCommand, CommandError
from django.core.management.color import no_style
from django.db import connection, transaction

from apps.locations.models import District, LocationState, Taluka, Village

DEFAULT_FILE = Path(settings.BASE_DIR) / "data" / "location_pincodes.csv"
BATCH = 2000

COLUMNS = [
    "id", "pincode", "office_name", "locality", "office_type",
    "office_type_label", "is_delivery", "taluka_id", "taluka_name",
    "district_id", "district_name", "state_id", "state_name",
    "head_office", "division", "region", "circle", "latitude", "longitude",
]

# Standard codes for states and union territories (LocationState.code)
STATE_CODES = {
    "andaman and nicobar islands": "AN",
    "andhra pradesh": "AP",
    "arunachal pradesh": "AR",
    "assam": "AS",
    "bihar": "BR",
    "chandigarh": "CH",
    "chhattisgarh": "CG",
    "delhi": "DL",
    "goa": "GA",
    "gujarat": "GJ",
    "haryana": "HR",
    "himachal pradesh": "HP",
    "jammu and kashmir": "JK",
    "jharkhand": "JH",
    "karnataka": "KA",
    "kerala": "KL",
    "ladakh": "LA",
    "lakshadweep": "LD",
    "madhya pradesh": "MP",
    "maharashtra": "MH",
    "manipur": "MN",
    "meghalaya": "ML",
    "mizoram": "MZ",
    "nagaland": "NL",
    "odisha": "OD",
    "puducherry": "PY",
    "punjab": "PB",
    "rajasthan": "RJ",
    "sikkim": "SK",
    "tamil nadu": "TN",
    "telangana": "TG",
    "the dadra and nagar haveli and daman and diu": "DH",
    "tripura": "TR",
    "uttar pradesh": "UP",
    "uttarakhand": "UK",
    "west bengal": "WB",
}


def clean(value, max_length=None):
    value = " ".join((value or "").split())
    if value.upper() in ("NA", "N/A", "NULL", "NONE"):
        value = ""
    return value[:max_length] if max_length else value


def to_int(value):
    value = clean(value)
    return int(value) if value.isdigit() else None


def to_decimal(value):
    value = clean(value)
    if not value:
        return None
    try:
        number = Decimal(value).quantize(Decimal("0.000001"))
    except InvalidOperation:
        return None
    return number if abs(number) <= 180 else None


def norm(name):
    return " ".join((name or "").lower().split())


class Command(BaseCommand):
    help = "Clear the location tables and load them from the India Post CSV."

    def add_arguments(self, parser):
        parser.add_argument("--file", default=str(DEFAULT_FILE),
                            help="CSV file (default: data/location_pincodes.csv)")
        parser.add_argument("--dry-run", action="store_true",
                            help="Read and check the CSV only; change nothing.")

    # ------------------------------------------------------------------
    def handle(self, *args, **opts):
        path = Path(opts["file"])
        if not path.exists():
            raise CommandError(f"CSV not found: {path}")

        started = time.monotonic()
        data = self.read_csv(path)
        self.print_summary(data)

        if opts["dry_run"]:
            self.stdout.write(self.style.WARNING("Dry run: nothing was changed."))
            return

        skipped_file = path.with_name(path.stem + "_skipped.csv")
        self.write_skipped(data["skipped"], skipped_file)

        with transaction.atomic():
            links = self.snapshot_links()
            with self.foreign_key_checks_off():
                self.clear_tables()
                self.insert(data)
                report = self.restore_links(links)
        self.reset_id_counters()

        self.stdout.write("")
        for line in report:
            self.stdout.write(line)
        self.stdout.write(self.style.SUCCESS(
            f"Done in {time.monotonic() - started:.0f}s: "
            f"{LocationState.objects.count()} states, "
            f"{District.objects.count()} districts, "
            f"{Taluka.objects.count()} talukas, "
            f"{Village.objects.count()} villages."
        ))
        if data["skipped"]:
            self.stdout.write(self.style.WARNING(
                f"{len(data['skipped'])} rows without state/district were skipped: "
                f"{skipped_file}"
            ))

    # ------------------------------------------------------------------
    def read_csv(self, path):
        states = OrderedDict()     # csv state_id -> name
        districts = OrderedDict()  # csv district_id -> (name, csv state_id)
        talukas = OrderedDict()    # csv taluka_id -> (name, csv district_id)
        villages = []
        skipped = []
        problems = Counter()

        with open(path, encoding="utf-8-sig", newline="") as f:
            reader = csv.DictReader(f)
            missing = [c for c in COLUMNS if c not in (reader.fieldnames or [])]
            if missing:
                raise CommandError(f"CSV is missing columns: {', '.join(missing)}")

            for row in reader:
                state_id = to_int(row["state_id"])
                district_id = to_int(row["district_id"])
                taluka_id = to_int(row["taluka_id"])

                if not state_id or not district_id:
                    skipped.append(row)
                    continue

                state_name = clean(row["state_name"], 100)
                district_name = clean(row["district_name"], 100)
                if states.setdefault(state_id, state_name) != state_name:
                    problems["state id with two names"] += 1
                if districts.setdefault(district_id, (district_name, state_id)) != (district_name, state_id):
                    problems["district id with two names/states"] += 1

                if taluka_id:
                    taluka_name = clean(row["taluka_name"], 100)
                    if talukas.setdefault(taluka_id, (taluka_name, district_id)) != (taluka_name, district_id):
                        problems["taluka id with two names/districts"] += 1
                else:
                    problems["villages without taluka"] += 1

                name = clean(row["locality"], 100) or clean(row["office_name"], 100)
                office_type = clean(row["office_type"]).upper()
                if office_type not in Village.OfficeType.values:
                    office_type = ""
                latitude = to_decimal(row["latitude"])
                longitude = to_decimal(row["longitude"])
                if latitude is None or longitude is None:
                    latitude = longitude = None
                    problems["villages without coordinates"] += 1

                pincode = clean(row["pincode"])
                if not (len(pincode) == 6 and pincode.isdigit()):
                    problems["bad pincode (left empty)"] += 1
                    pincode = ""

                villages.append(dict(
                    external_id=to_int(row["id"]),
                    district=district_id,
                    taluka=taluka_id,
                    name=name,
                    pincode=pincode,
                    office_name=clean(row["office_name"], 100),
                    office_type=office_type,
                    is_delivery=clean(row["is_delivery"]).lower() in ("yes", "y", "true", "1"),
                    head_office=clean(row["head_office"], 100),
                    division=clean(row["division"], 100),
                    region=clean(row["region"], 100),
                    circle=clean(row["circle"], 100),
                    latitude=latitude,
                    longitude=longitude,
                ))

        if not villages:
            raise CommandError("No usable rows in the CSV.")
        return dict(states=states, districts=districts, talukas=talukas,
                    villages=villages, skipped=skipped, problems=problems,
                    fieldnames=reader.fieldnames)

    def print_summary(self, data):
        self.stdout.write(
            f"CSV: {len(data['states'])} states, {len(data['districts'])} districts, "
            f"{len(data['talukas'])} talukas, {len(data['villages'])} villages, "
            f"{len(data['skipped'])} rows skipped (no state/district)."
        )
        for problem, count in sorted(data["problems"].items()):
            self.stdout.write(f"  - {problem}: {count}")

    def write_skipped(self, rows, path):
        if not rows:
            return
        with open(path, "w", encoding="utf-8", newline="") as f:
            writer = csv.DictWriter(f, fieldnames=list(rows[0].keys()))
            writer.writeheader()
            writer.writerows(rows)

    # ------------------------------------------------------------------
    # Links from other tables (caretaker profiles, admin regions ...)
    # ------------------------------------------------------------------
    LOCATION_MODELS = (LocationState, District, Taluka, Village)

    def related_fields(self):
        """Every foreign key outside this app that points at a location."""
        for model in self.LOCATION_MODELS:
            for rel in model._meta.related_objects:
                if rel.one_to_many or rel.one_to_one:
                    if rel.related_model in self.LOCATION_MODELS:
                        continue
                    yield rel.related_model, rel.field, model

    @staticmethod
    def location_key(model, obj):
        """A name-based key that survives the reload."""
        if model is LocationState:
            return (norm(obj.name),)
        if model is District:
            return (norm(obj.state.name), norm(obj.name))
        if model is Taluka:
            return (norm(obj.district.state.name), norm(obj.district.name), norm(obj.name))
        return (norm(obj.district.state.name), norm(obj.district.name),
                norm(obj.taluka.name) if obj.taluka_id else "",
                norm(obj.name), obj.pincode or "")

    def snapshot_links(self):
        links = []
        for rel_model, field, loc_model in self.related_fields():
            used_ids = set(rel_model.objects.exclude(**{f"{field.attname}__isnull": True})
                           .values_list(field.attname, flat=True))
            if not used_ids:
                continue
            related = ["state"] if loc_model is District else \
                      ["district__state"] if loc_model is Taluka else \
                      ["district__state", "taluka"] if loc_model is Village else []
            keys = {obj.pk: self.location_key(loc_model, obj)
                    for obj in loc_model.objects.select_related(*related).filter(pk__in=used_ids)}
            rows = list(rel_model.objects.exclude(**{f"{field.attname}__isnull": True})
                        .values_list("pk", field.attname))
            links.append((rel_model, field, loc_model,
                          [(pk, keys.get(loc_id)) for pk, loc_id in rows]))
        return links

    def restore_links(self, links):
        if not links:
            return ["No other records pointed at locations."]
        lookups = {}
        report = []
        for rel_model, field, loc_model, rows in links:
            if loc_model not in lookups:
                lookups[loc_model] = self.build_lookup(loc_model)
            lookup = lookups[loc_model]
            matched = cleared = deleted = 0
            for pk, key in rows:
                new_id = None
                for candidate in self.candidate_keys(loc_model, key):
                    new_id = lookup.get(candidate)
                    if new_id is not None:
                        break
                if new_id is not None:
                    rel_model.objects.filter(pk=pk).update(**{field.attname: new_id})
                    matched += 1
                elif field.null:
                    rel_model.objects.filter(pk=pk).update(**{field.attname: None})
                    cleared += 1
                else:
                    rel_model.objects.filter(pk=pk)._raw_delete(rel_model.objects.db)
                    deleted += 1
            line = (f"{rel_model._meta.label}.{field.name}: {matched} re-linked, "
                    f"{cleared} set empty, {deleted} deleted (not found in new data)")
            report.append(self.style.WARNING(line) if cleared or deleted else line)
        return report

    def build_lookup(self, model):
        lookup = {}
        related = {District: ["state"], Taluka: ["district__state"],
                   Village: ["district__state", "taluka"]}.get(model, [])
        for obj in model.objects.select_related(*related).order_by("pk").iterator(chunk_size=5000):
            key = self.location_key(model, obj)
            lookup.setdefault(key, obj.pk)
            if model is Village:
                state, district, taluka, name, pincode = key
                # same taluka and name, any pincode
                lookup.setdefault((state, district, taluka, name, "*"), obj.pk)
                # same district, name and pincode, any taluka
                lookup.setdefault((state, district, "*", name, pincode), obj.pk)
        return lookup

    @staticmethod
    def candidate_keys(model, key):
        """Keys to try, best match first."""
        if not key:
            return []
        if model is not Village:
            return [key]
        state, district, taluka, name, pincode = key
        return [key,
                (state, district, taluka, name, "*"),
                (state, district, "*", name, pincode)]

    # ------------------------------------------------------------------
    # Clear + insert
    # ------------------------------------------------------------------
    class foreign_key_checks_off:
        """MySQL checks every foreign key at once, so the old rows can't
        be deleted while profiles still point at them. Turn the check
        off for this connection while we reload and re-link. SQLite and
        PostgreSQL check at commit, after everything is re-linked."""
        def __enter__(self):
            if connection.vendor == "mysql":
                with connection.cursor() as c:
                    c.execute("SET FOREIGN_KEY_CHECKS = 0")

        def __exit__(self, *exc):
            if connection.vendor == "mysql":
                with connection.cursor() as c:
                    c.execute("SET FOREIGN_KEY_CHECKS = 1")

    def clear_tables(self):
        self.stdout.write("Clearing old locations ...")
        with connection.cursor() as c:
            for model in (Village, Taluka, District, LocationState):
                c.execute(f"DELETE FROM {connection.ops.quote_name(model._meta.db_table)}")
        # New rows get explicit ids 1, 2, 3 ...; reset_id_counters()
        # then moves the auto-increment counters after the last one.

    def reset_id_counters(self):
        """Next hand-made row continues after the last imported id."""
        models = [LocationState, District, Taluka, Village]
        with connection.cursor() as c:
            if connection.vendor == "mysql":
                # MySQL sets the counter to max(id) + 1 when asked for 1.
                # (ALTER TABLE commits by itself, so it runs last.)
                for model in models:
                    c.execute(f"ALTER TABLE {connection.ops.quote_name(model._meta.db_table)} "
                              "AUTO_INCREMENT = 1")
            elif connection.vendor == "sqlite":
                for model in models:
                    table = model._meta.db_table
                    c.execute(f"UPDATE sqlite_sequence SET seq = "
                              f"(SELECT COALESCE(MAX(id), 0) FROM {connection.ops.quote_name(table)}) "
                              f"WHERE name = %s", [table])
            else:  # PostgreSQL and others
                for sql in connection.ops.sequence_reset_sql(no_style(), models):
                    c.execute(sql)

    def insert(self, data):
        self.stdout.write("Inserting states, districts, talukas ...")
        used_codes = set()
        state_pk, states = {}, []
        for n, (ext_id, name) in enumerate(data["states"].items(), start=1):
            code = STATE_CODES.get(norm(name)) or f"S{ext_id}"
            if code in used_codes:
                code = f"S{ext_id}"
            used_codes.add(code)
            state_pk[ext_id] = n
            states.append(LocationState(id=n, external_id=ext_id, name=name, code=code))
        LocationState.objects.bulk_create(states, batch_size=BATCH)

        district_pk, districts = {}, []
        for n, (ext_id, (name, state_ext)) in enumerate(data["districts"].items(), start=1):
            district_pk[ext_id] = n
            districts.append(District(id=n, external_id=ext_id, name=name,
                                      state_id=state_pk[state_ext]))
        District.objects.bulk_create(districts, batch_size=BATCH)

        taluka_pk, talukas = {}, []
        for n, (ext_id, (name, district_ext)) in enumerate(data["talukas"].items(), start=1):
            taluka_pk[ext_id] = n
            talukas.append(Taluka(id=n, external_id=ext_id, name=name,
                                  district_id=district_pk[district_ext]))
        Taluka.objects.bulk_create(talukas, batch_size=BATCH)

        total = len(data["villages"])
        self.stdout.write(f"Inserting {total} villages ...")
        batch = []
        for n, v in enumerate(data["villages"], start=1):
            batch.append(Village(
                id=n,
                district_id=district_pk[v["district"]],
                taluka_id=taluka_pk.get(v["taluka"]) if v["taluka"] else None,
                **{k: v[k] for k in v if k not in ("district", "taluka")},
            ))
            if len(batch) >= BATCH:
                Village.objects.bulk_create(batch)
                batch = []
                if n % 20000 < BATCH:
                    self.stdout.write(f"  {n}/{total}")
        if batch:
            Village.objects.bulk_create(batch)
