from django.utils import timezone
from django.utils.dateparse import parse_datetime
from rest_framework.exceptions import ValidationError


def check_last_updated(request, obj):
    """Return true when the optional optimistic-lock timestamp matches."""
    value = request.data.get("last_updated_at")
    if value in (None, ""):
        return True
    sent = parse_datetime(str(value))
    if sent is None:
        raise ValidationError({
            "last_updated_at": ["A valid timestamp is required."]
        })
    if timezone.is_naive(sent):
        sent = timezone.make_aware(sent, timezone.get_current_timezone())
    current = obj.updated_at
    if timezone.is_naive(current):
        current = timezone.make_aware(current, timezone.get_current_timezone())
    if sent != current:
        return False
    return True
