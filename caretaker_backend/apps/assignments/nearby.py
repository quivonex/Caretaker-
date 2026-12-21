"""Caretakers for a care request, nearest first.

The care request's place is its address pincode (or the care center's
pincode for a center stay). A caretaker's place is their village, else
their pincode, else where they last checked in. Places are turned into
latitude / longitude with the imported village list; when a place has no
coordinates, a closer pincode number counts as nearer.
"""
from math import asin, cos, radians, sin, sqrt

from django.db.models import Avg, Count

from apps.care_requests.scheduling import busy_caretakers, clash_label


def _pin(value):
    value = "".join(ch for ch in str(value or "") if ch.isdigit())
    return value if len(value) == 6 else None


class _PinCoords:
    """Average village coordinates of a pincode, looked up once."""

    def __init__(self):
        self._cache = {}

    def __call__(self, pincode):
        pincode = _pin(pincode)
        if not pincode:
            return None
        if pincode not in self._cache:
            from apps.locations.models import Village
            row = Village.objects.filter(
                pincode=pincode, latitude__isnull=False, longitude__isnull=False,
            ).aggregate(lat=Avg("latitude"), lng=Avg("longitude"))
            self._cache[pincode] = (
                (float(row["lat"]), float(row["lng"])) if row["lat"] is not None else None)
        return self._cache[pincode]


def km_between(a, b):
    lat1, lng1 = map(radians, a)
    lat2, lng2 = map(radians, b)
    h = sin((lat2 - lat1) / 2) ** 2 + cos(lat1) * cos(lat2) * sin((lng2 - lng1) / 2) ** 2
    return 2 * 6371 * asin(sqrt(h))


def request_place(care_request):
    """(pincode, label) of where the caretaker has to go."""
    center = care_request.care_center if care_request.care_location == "CENTER" else None
    if center is not None and _pin(center.pincode):
        return _pin(center.pincode), ", ".join(
            x for x in [center.name, center.city, center.pincode] if x)
    a = care_request.address
    if a is None:
        return None, None
    return _pin(a.pincode), ", ".join(x for x in [a.city, a.pincode] if x)


def caretaker_point(profile, pin_coords):
    v = profile.village
    if v is not None and v.latitude is not None and v.longitude is not None:
        return float(v.latitude), float(v.longitude)
    for pin in (profile.pincode, getattr(v, "pincode", None)):
        point = pin_coords(pin)
        if point:
            return point
    from apps.attendance.models import Attendance
    last = Attendance.objects.filter(
        caretaker_id=profile.user_id, check_in_latitude__isnull=False,
    ).order_by("-check_in").values("check_in_latitude", "check_in_longitude").first()
    if last and last["check_in_longitude"] is not None:
        return float(last["check_in_latitude"]), float(last["check_in_longitude"])
    return None


def caretaker_candidates(care_request, profiles):
    """One row per caretaker profile, nearest first.

    busy: already accepted another request at the same date / time; shown
    but cannot be picked. already_assigned: this request is already with
    them (waiting or accepted)."""
    from .models import Assignment

    pin_coords = _PinCoords()
    pincode, place = request_place(care_request)
    target = pin_coords(pincode)

    profiles = list(profiles)
    ids = [p.user_id for p in profiles]
    busy = busy_caretakers(care_request, ids)
    on_request = dict(
        Assignment.objects.filter(
            care_request=care_request, is_active=True, caretaker_id__in=ids,
        ).order_by("assigned_at").values_list("caretaker_id", "status"))
    active_jobs = dict(
        (row["caretaker_id"], row["n"]) for row in Assignment.objects.filter(
            is_active=True, status="ACCEPTED", caretaker_id__in=ids,
        ).values("caretaker_id").annotate(n=Count("id")))

    rows = []
    for p in profiles:
        point = caretaker_point(p, pin_coords)
        km = round(km_between(target, point), 1) if target and point else None
        own_pin = _pin(p.pincode) or _pin(getattr(p.village, "pincode", None))
        pin_gap = abs(int(own_pin) - int(pincode)) if own_pin and pincode else None
        if km is None and pin_gap == 0:
            km_label = "Same pincode"
        elif km is None:
            km_label = "Distance not known"
        elif km < 1:
            km_label = "Under 1 km"
        else:
            km_label = f"{km:g} km"
        status = on_request.get(p.user_id)
        clash = busy.get(p.user_id)
        already = status in ("ASSIGNED", "ACCEPTED", "COMPLETED")
        reason = None
        if clash is not None:
            reason = f"Busy: accepted {clash_label(clash)}"
        elif already:
            reason = "Already has this request"
        rows.append({
            "caretaker_id": p.user_id,
            "profile_id": p.id,
            "name": p.user.get_full_name() or p.user.email,
            "phone": p.user.phone,
            "employee_code": p.employee_code,
            "gender": p.gender,
            "experience_years": p.experience_years,
            "village": getattr(p.village, "name", None),
            "taluka": getattr(p.taluka, "name", None),
            "district": getattr(p.district, "name", None),
            "pincode": own_pin,
            "distance_km": km,
            "distance_label": km_label,
            "active_jobs": active_jobs.get(p.user_id, 0),
            "request_status": status,
            "busy": clash is not None,
            "busy_with_request": clash.id if clash is not None else None,
            "already_assigned": already,
            "selectable": clash is None and not already,
            "reason": reason,
        })

    def order(row):
        return (
            row["distance_km"] is None,
            row["distance_km"] if row["distance_km"] is not None else 0,
            row["pincode"] is None,
            abs(int(row["pincode"]) - int(pincode)) if row["pincode"] and pincode else 0,
            row["name"].lower(),
        )

    rows.sort(key=order)
    return {"place": place, "pincode": pincode, "caretakers": rows}
