import re


def normalize_phone(value):
    """Return a normalized 10-digit Indian phone, or None for empty."""
    if value in (None, ""):
        return None
    phone = re.sub(r"\s+", "", str(value).strip())
    if phone.startswith("+91"):
        phone = phone[3:]
    elif phone.startswith("0"):
        phone = phone[1:]
    if not re.fullmatch(r"[6-9]\d{9}", phone):
        raise ValueError("Phone number must have 10 digits and start with 6 to 9.")
    return phone
