from datetime import date, datetime, time
from decimal import Decimal, InvalidOperation

from django.utils.dateparse import parse_date, parse_datetime, parse_time
from rest_framework.exceptions import ValidationError


def _missing(data, name):
    if hasattr(data, "get"):
        return name not in data or data.get(name) in (None, "")
    return name not in data or data[name] in (None, "")


def _fail(name, message):
    raise ValidationError({name: [message]})


def read_id(data, name, required=True):
    """Return a positive integer from request data."""
    if _missing(data, name):
        if required:
            _fail(name, "This field is required.")
        return None
    value = data.get(name)
    if isinstance(value, bool):
        _fail(name, "A positive integer is required.")
    try:
        result = int(value)
    except (TypeError, ValueError, OverflowError):
        _fail(name, "A positive integer is required.")
    if isinstance(value, float) and not value.is_integer():
        _fail(name, "A positive integer is required.")
    if isinstance(value, str) and value.strip() != str(result):
        _fail(name, "A positive integer is required.")
    if result <= 0:
        _fail(name, "A positive integer is required.")
    return result


def read_ids(data, name, required=True):
    """Read a list of positive integer ids."""
    if _missing(data, name):
        if required:
            _fail(name, "This field is required.")
        return None
    value = data.get(name)
    if isinstance(value, str):
        value = [x for x in value.replace("[", "").replace("]", "").split(",")
                 if x.strip()]
    if not isinstance(value, (list, tuple)):
        _fail(name, "A list of positive integers is required.")
    result = []
    for item in value:
        result.append(read_id({name: item}, name))
    return result


def read_date(data, name, required=True):
    """Read an ISO date, datetime or time value."""
    if _missing(data, name):
        if required:
            _fail(name, "This field is required.")
        return None
    value = data.get(name)
    if isinstance(value, (datetime, date, time)):
        return value
    if not isinstance(value, str):
        _fail(name, "A valid date or time is required.")
    text = value.strip()
    parsed = parse_date(text)
    if parsed is not None:
        return parsed
    parsed = parse_datetime(text)
    if parsed is not None:
        return parsed
    parsed = parse_time(text)
    if parsed is not None:
        return parsed
    _fail(name, "A valid date or time is required.")


def read_decimal(data, name, required=True, max_digits=None,
                 decimal_places=None):
    if _missing(data, name):
        if required:
            _fail(name, "This field is required.")
        return None
    value = data.get(name)
    if isinstance(value, bool):
        _fail(name, "A valid number is required.")
    try:
        result = Decimal(str(value))
    except (InvalidOperation, TypeError, ValueError):
        _fail(name, "A valid number is required.")
    if not result.is_finite():
        _fail(name, "A valid number is required.")
    if max_digits is not None:
        digits = len(result.as_tuple().digits) + max(result.as_tuple().exponent, 0)
        if digits > max_digits:
            _fail(name, f"Ensure this number has no more than {max_digits} digits.")
    if decimal_places is not None:
        places = max(-result.as_tuple().exponent, 0)
        if places > decimal_places:
            _fail(name, f"Ensure this number has no more than {decimal_places} decimal places.")
    return result


def read_text(data, name, required=True, max_length=None, strip=True):
    if _missing(data, name):
        if required:
            _fail(name, "This field is required.")
        return None
    value = data.get(name)
    if not isinstance(value, str):
        _fail(name, "A text value is required.")
    result = value.strip() if strip else value
    if required and not result:
        _fail(name, "This field is required.")
    if max_length is not None and len(result) > max_length:
        _fail(name, f"Ensure this field has no more than {max_length} characters.")
    return result


def read_bool(data, name, required=True):
    if _missing(data, name):
        if required:
            _fail(name, "This field is required.")
        return None
    value = data.get(name)
    if isinstance(value, bool):
        return value
    if isinstance(value, str) and value.lower() in ("true", "false"):
        return value.lower() == "true"
    if isinstance(value, int) and value in (0, 1):
        return bool(value)
    _fail(name, "A boolean value is required.")


def copy_data(data):
    """Copy multipart data without losing repeated fields."""
    if not hasattr(data, "getlist"):
        return dict(data)
    return {
        key: data.getlist(key) if len(data.getlist(key)) > 1 else data[key]
        for key in data
    }


def copy_request_data(request):
    return copy_data(request.data)
