import csv
import shutil
import tempfile
from io import StringIO
from pathlib import Path

from django.core.management import call_command
from django.test import TestCase, TransactionTestCase
from rest_framework.test import APIClient

from apps.accounts.models import User
from apps.caretakers.models import CaretakerProfile

from .models import District, LocationState, Taluka, Village

HEADER = ["id", "pincode", "office_name", "locality", "office_type",
          "office_type_label", "is_delivery", "taluka_id", "taluka_name",
          "district_id", "district_name", "state_id", "state_name",
          "head_office", "division", "region", "circle", "latitude", "longitude"]

ROWS = [
    # full rows: two talukas in Pune, one in Mumbai
    ["10", "411018", "Pimpri SO", "Pimpri", "PO", "Sub office", "Yes",
     "500", "Haveli", "50", "Pune", "20", "Maharashtra",
     "Pune City HO", "Pune Division", "Pune Region", "Maharashtra Circle",
     "18.62", "73.80"],
    ["11", "411018", "Pimpri Gaon BO", "Pimpri", "BO", "Branch office", "No",
     "500", "Haveli", "50", "Pune", "20", "Maharashtra",
     "Pune City HO", "Pune Division", "Pune Region", "Maharashtra Circle", "", ""],
    ["12", "412105", "Chakan SO", "Chakan", "PO", "Sub office", "Yes",
     "501", "Khed", "50", "Pune", "20", "Maharashtra",
     "", "Pune Division", "", "Maharashtra Circle", "18.76", "73.86"],
    # no taluka: sits under the district
    ["13", "400001", "Mumbai GPO", "Fort", "HO", "Head office", "Yes",
     "", "", "51", "Mumbai", "20", "Maharashtra",
     "", "Mumbai Division", "", "Maharashtra Circle", "18.94", "72.83"],
    # no state / district: skipped
    ["14", "121999", "NDC Faridabad", "NDC Faridabad", "PO", "Sub office", "Yes",
     "", "", "", "", "", "",
     "", "Faridabad Division", "", "Haryana Circle", "28.39", "77.30"],
    ["15", "110001", "Baroda House SO", "Baroda House", "PO", "Sub office", "No",
     "600", "New Delhi", "60", "New Delhi", "8", "Delhi",
     "Indraprastha", "New Delhi Central Division", "", "Delhi Circle", "28.6", "77.2"],
]


class ImportLocationsTests(TransactionTestCase):
    # TransactionTestCase: on MySQL the command's ALTER TABLE commits by
    # itself, which a normal TestCase (one big transaction) can't undo.
    def setUp(self):
        self.dir = Path(tempfile.mkdtemp())
        self.csv = self.dir / "locations.csv"
        with open(self.csv, "w", encoding="utf-8-sig", newline="") as f:
            writer = csv.writer(f)
            writer.writerow(HEADER)
            writer.writerows(ROWS)

    def tearDown(self):
        shutil.rmtree(self.dir)

    def run_import(self, *args):
        out = StringIO()
        call_command("import_locations", "--file", str(self.csv), *args, stdout=out)
        return out.getvalue()

    def test_dry_run_changes_nothing(self):
        out = self.run_import("--dry-run")
        self.assertIn("2 states, 3 districts, 3 talukas, 5 villages, 1 rows skipped", out)
        self.assertEqual(Village.objects.count(), 0)

    def test_full_import(self):
        self.run_import()
        self.assertEqual(LocationState.objects.count(), 2)
        self.assertEqual(District.objects.count(), 3)
        self.assertEqual(Taluka.objects.count(), 3)
        self.assertEqual(Village.objects.count(), 5)

        # ids start at 1 in CSV order; CSV ids kept in external_id
        self.assertEqual(list(Village.objects.order_by("id").values_list("id", "external_id")),
                         [(1, 10), (2, 11), (3, 12), (4, 13), (5, 15)])
        mh = LocationState.objects.get(id=1)
        self.assertEqual((mh.name, mh.code, mh.external_id), ("Maharashtra", "MH", 20))
        self.assertEqual(LocationState.objects.get(name="Delhi").code, "DL")

        pimpri = Village.objects.get(external_id=10)
        self.assertEqual(pimpri.taluka.name, "Haveli")
        self.assertEqual(pimpri.district.name, "Pune")
        self.assertEqual(pimpri.office_type, "PO")
        self.assertEqual(str(pimpri.latitude), "18.620000")
        branch = Village.objects.get(external_id=11)
        self.assertFalse(branch.is_delivery)
        self.assertIsNone(branch.latitude)

        fort = Village.objects.get(external_id=13)
        self.assertIsNone(fort.taluka)
        self.assertEqual(fort.district.name, "Mumbai")

        skipped = self.dir / "locations_skipped.csv"
        self.assertTrue(skipped.exists())
        self.assertIn("NDC Faridabad", skipped.read_text(encoding="utf-8"))

    def test_reimport_clears_and_starts_from_1_again(self):
        self.run_import()
        self.run_import()
        self.assertEqual(Village.objects.count(), 5)
        self.assertEqual(Village.objects.order_by("id").first().id, 1)
        self.assertEqual(LocationState.objects.order_by("id").first().id, 1)

    def test_existing_profiles_are_relinked_by_name(self):
        # Old, hand-entered locations with other ids
        state = LocationState.objects.create(id=900, name="Maharashtra", code="MAH")
        district = District.objects.create(id=900, state=state, name="Pune")
        taluka = Taluka.objects.create(id=900, district=district, name="Khed")
        village = Village.objects.create(id=900, district=district, taluka=taluka,
                                         name="Chakan", pincode="412105")
        gone = LocationState.objects.create(id=901, name="Nowhere", code="NW")
        user = User.objects.create_user(email="ct@example.com", password="x-Pass-1234",
                                        role="CARETAKER")
        profile = CaretakerProfile.objects.create(
            user=user, employee_code="CT-1", state=state, district=district,
            taluka=taluka, village=village)
        user2 = User.objects.create_user(email="ct2@example.com", password="x-Pass-1234",
                                         role="CARETAKER")
        other = CaretakerProfile.objects.create(user=user2, employee_code="CT-2", state=gone)

        out = self.run_import()

        profile.refresh_from_db()
        self.assertEqual(profile.state.name, "Maharashtra")
        self.assertEqual(profile.district.name, "Pune")
        self.assertEqual(profile.taluka.name, "Khed")
        self.assertEqual(profile.village.external_id, 12)
        self.assertLess(profile.village_id, 900)
        other.refresh_from_db()
        self.assertIsNone(other.state)
        self.assertIn("1 set empty", out)
        self.assertFalse(LocationState.objects.filter(id__in=[900, 901]).exists())

    def test_village_matched_with_other_pincode_or_taluka(self):
        state = LocationState.objects.create(id=900, name="Maharashtra", code="MAH")
        district = District.objects.create(id=900, state=state, name="Pune")
        wrong_taluka = Taluka.objects.create(id=900, district=district, name="Old taluka")
        khed = Taluka.objects.create(id=901, district=district, name="Khed")
        old_pin = Village.objects.create(id=900, district=district, taluka=khed,
                                         name="Chakan", pincode="400000")
        old_taluka = Village.objects.create(id=901, district=district, taluka=wrong_taluka,
                                            name="Chakan", pincode="412105")
        no_match = Village.objects.create(id=902, district=district, taluka=khed,
                                          name="Nowhere", pincode="412105")
        for n, v in enumerate([old_pin, old_taluka, no_match]):
            user = User.objects.create_user(email=f"v{n}@example.com", password="x-Pass-1234")
            CaretakerProfile.objects.create(user=user, employee_code=f"V{n}", village=v)

        self.run_import()

        villages = list(CaretakerProfile.objects.order_by("employee_code")
                        .values_list("village__external_id", flat=True))
        self.assertEqual(villages, [12, 12, None])

    def test_hand_made_village_gets_next_id(self):
        self.run_import()
        district = District.objects.get(name="Pune")
        v = Village.objects.create(district=district, name="New place", pincode="411001")
        self.assertEqual(v.id, 6)


class LocationApiTests(TestCase):
    @classmethod
    def setUpTestData(cls):
        mh = LocationState.objects.create(name="Maharashtra", code="MH")
        cls.pune = District.objects.create(state=mh, name="Pune")
        cls.haveli = Taluka.objects.create(district=cls.pune, name="Haveli")
        Village.objects.create(district=cls.pune, taluka=cls.haveli, name="Pimpri",
                               pincode="411018", office_name="Pimpri SO", office_type="PO")
        Village.objects.create(district=cls.pune, taluka=cls.haveli, name="Pimpri",
                               pincode="411017", office_name="Pimpri Colony SO", office_type="PO")
        Village.objects.create(district=cls.pune, name="Lonavala", pincode="410401")
        cls.admin = User.objects.create_user(email="sa@example.com", password="x-Pass-1234",
                                             role="SUPER_ADMIN")

    def setUp(self):
        self.client = APIClient()
        self.client.force_authenticate(self.admin)

    def post(self, url, data):
        return self.client.post(f"/api/locations/{url}", data, format="json")

    def test_pincode_lookup(self):
        res = self.post("pincode/lookup/", {"pincode": "411018"})
        self.assertEqual(res.status_code, 200)
        data = res.json()["data"]
        self.assertEqual(data["district"]["name"], "Pune")
        self.assertEqual(data["state"]["name"], "Maharashtra")
        self.assertEqual(data["taluka"], {"id": self.haveli.id, "name": "Haveli"})
        self.assertEqual(data["talukas"], [{"id": self.haveli.id, "name": "Haveli",
                                            "district_id": self.pune.id}])
        self.assertEqual(data["village_count"], 1)
        # GET works too
        res = self.client.get("/api/locations/pincode/lookup/?pincode=411018")
        self.assertEqual(res.json()["data"]["district"]["name"], "Pune")
        self.assertEqual(data["villages"][0]["label"], "Pimpri (411018)")
        self.assertEqual(self.post("pincode/lookup/", {"pincode": "999999"}).status_code, 404)
        # Lonavala has no taluka
        self.assertIsNone(self.post("pincode/lookup/", {"pincode": "410401"}).json()["data"]["taluka"])
        self.assertEqual(self.post("pincode/lookup/", {"pincode": "12"}).status_code, 400)

    def test_pincode_across_two_districts(self):
        satara = District.objects.create(state=self.pune.state, name="Satara")
        Village.objects.create(district=satara, name="Border", pincode="411018")
        Village.objects.create(district=satara, name="Border 2", pincode="411018")
        data = self.post("pincode/lookup/", {"pincode": "411018"}).json()["data"]
        self.assertEqual(data["district"]["name"], "Satara")   # most villages
        self.assertIsNone(data["taluka"])
        self.assertEqual({d["name"] for d in data["districts"]}, {"Pune", "Satara"})
        self.assertEqual(data["village_count"], 3)

    def test_village_list_filters(self):
        res = self.post("village/list/", {"taluka_id": self.haveli.id}).json()
        self.assertEqual(res["count"], 2)
        res = self.post("village/list/", {"district_id": self.pune.id, "no_taluka": True}).json()
        self.assertEqual([v["name"] for v in res["data"]], ["Lonavala"])
        self.assertIsNone(res["data"][0]["taluka_name"])
        res = self.post("village/list/", {"search": "4104"}).json()
        self.assertEqual(res["count"], 1)
        res = self.post("village/list/", {"limit": 1}).json()
        self.assertEqual((res["count"], len(res["data"])), (3, 1))

    def test_create_village_without_taluka_and_duplicate_check(self):
        res = self.post("village/create/", {"district": self.pune.id, "name": "Khandala",
                                            "pincode": "410301"})
        self.assertEqual(res.status_code, 201, res.content)
        self.assertIsNone(res.json()["data"]["taluka"])
        res = self.post("village/create/", {"district": self.pune.id, "name": "khandala",
                                            "pincode": "410301"})
        self.assertEqual(res.status_code, 400)
        # district filled from the taluka
        res = self.post("village/create/", {"taluka": self.haveli.id, "name": "Wakad",
                                            "pincode": "411057"})
        self.assertEqual(res.status_code, 201, res.content)
        self.assertEqual(res.json()["data"]["district"], self.pune.id)
