"""Location + live-photo checks for caretaker attendance.

The app reads GPS with the phone's mock-location flag and takes a photo
with the camera (gallery is not allowed). The server checks again and
refuses fake locations, missing coordinates or a missing photo."""
from decimal import Decimal, InvalidOperation

MAX_ACCURACY_METRES = 200  # a fix worse than this is refused
MAX_PHOTO_BYTES = 8 * 1024 * 1024


class LocationError(Exception):
    pass


def _truthy(value):
    return str(value).strip().lower() in ("1", "true", "yes", "on")


def read_location(data, prefix):
    """Returns (lat, lng, accuracy, address) from check_in_* / check_out_*."""
    if _truthy(data.get("is_mocked")) or _truthy(data.get(f"{prefix}_is_mocked")):
        raise LocationError(
            "Fake (mock) location detected. Turn off mock location apps "
            "and developer mock location, then try again."
        )
    try:
        lat = Decimal(str(data.get(f"{prefix}_latitude")))
        lng = Decimal(str(data.get(f"{prefix}_longitude")))
    except (InvalidOperation, TypeError, ValueError):
        raise LocationError("Current location is required. Please turn on GPS.")
    if not (-90 <= lat <= 90 and -180 <= lng <= 180) or (lat == 0 and lng == 0):
        raise LocationError("Invalid location. Please try again.")

    accuracy = data.get(f"{prefix}_accuracy")
    try:
        accuracy = Decimal(str(accuracy)) if accuracy not in (None, "") else None
    except InvalidOperation:
        accuracy = None
    if accuracy is not None and accuracy > MAX_ACCURACY_METRES:
        raise LocationError(
            f"Location is not accurate enough (±{int(accuracy)} m). "
            "Move to an open area and try again."
        )
    return (round(lat, 6), round(lng, 6), accuracy,
            (data.get(f"{prefix}_location") or "").strip() or None)


def read_photo(files, field):
    photo = files.get(field)
    if not photo:
        raise LocationError("A live photo is required for attendance.")
    if photo.size > MAX_PHOTO_BYTES:
        raise LocationError("Photo is too large (max 8 MB).")
    # Some clients send application/octet-stream, so check the bytes.
    try:
        from PIL import Image
        Image.open(photo).verify()
    except Exception:
        raise LocationError("Please upload a photo taken with the camera.")
    finally:
        photo.seek(0)
    return photo
