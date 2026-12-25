"""Date / time rules for care requests, assignments and time slots.

* Nothing can be booked in the past: a start date before today, or today
  with a start time that has already gone, is refused.
* Two care requests clash when their days overlap and their daily duty
  hours overlap. A caretaker who already accepted a request cannot be
  given another one that clashes with it.
"""
from datetime import timedelta

from django.utils import timezone

DAY_MINUTES = 24 * 60


def now_local():
    return timezone.localtime(timezone.now())


def past_error(date, time=None):
    """Message when [date] (and [time]) is before now, else None."""
    if date is None:
        return None
    now = now_local()
    if date < now.date():
        return "Date cannot be in the past. Choose today or a later date."
    if time is not None and date == now.date() and time <= now.time().replace(second=0, microsecond=0):
        return "Time has already passed. Choose a later time."
    return None


def future_error(date):
    """Refuse a booking more than 365 days ahead."""
    if date and date > now_local().date() + timedelta(days=365):
        return "Booking cannot be more than 365 days ahead."
    return None


def request_start_time(cr):
    return cr.time_from or cr.preferred_time


def request_start_error(cr):
    """Message when the request's start date / time has already gone."""
    return past_error(cr.preferred_date, request_start_time(cr))


def job_last_day(cr):
    """Date of the last day of a booking."""
    return cr.preferred_date + timedelta(days=max(int(cr.duration_days or 1), 1) - 1)


def _days(cr):
    return cr.preferred_date, job_last_day(cr)


def _minutes(t):
    return t.hour * 60 + t.minute


def _hours(cr):
    """Daily duty window in minutes, or None for "any time of the day".
    A window that passes midnight (20:00 to 08:00) ends the next day."""
    start = request_start_time(cr)
    if start is None:
        return None
    a = _minutes(start)
    if cr.time_to is None:
        return a, a + 60  # Only a start time: count one hour.
    b = _minutes(cr.time_to)
    if b <= a:
        b += DAY_MINUTES
    return a, b


def requests_overlap(one, two):
    """True when two care requests need the caretaker at the same time."""
    s1, e1 = _days(one)
    s2, e2 = _days(two)
    # Night shifts reach into the next day.
    h1, h2 = _hours(one), _hours(two)
    if h1 and h1[1] > DAY_MINUTES:
        e1 += timedelta(days=1)
    if h2 and h2[1] > DAY_MINUTES:
        e2 += timedelta(days=1)
    if s1 > e2 or s2 > e1:
        return False
    if h1 is None or h2 is None:
        return True
    for shift in (-DAY_MINUTES, 0, DAY_MINUTES):
        if h1[0] < h2[1] + shift and h2[0] + shift < h1[1]:
            return True
    return False


def busy_caretakers(care_request, caretaker_ids=None):
    """{caretaker_id: clashing CareRequest} for caretakers who already
    accepted another request at the same date and time."""
    from apps.assignments.models import Assignment

    jobs = Assignment.objects.filter(
        is_active=True, status="ACCEPTED",
    ).exclude(care_request_id=care_request.id).select_related(
        "care_request__patient")
    if caretaker_ids is not None:
        jobs = jobs.filter(caretaker_id__in=list(caretaker_ids))
    # Only requests whose days can touch this one.
    _, end = _days(care_request)
    jobs = jobs.filter(care_request__preferred_date__lte=end + timedelta(days=1))
    busy = {}
    for job in jobs:
        other = job.care_request
        if job.caretaker_id not in busy and requests_overlap(care_request, other):
            busy[job.caretaker_id] = other
    return busy


def clash_label(other):
    """Short text for the clashing job, e.g. "Ramesh - 22 Dec 2026, 09:00 to 17:00"."""
    when = other.preferred_date.strftime("%d %b %Y")
    start = request_start_time(other)
    if start is not None:
        when += f", {start.strftime('%H:%M')}"
        if other.time_to is not None:
            when += f" to {other.time_to.strftime('%H:%M')}"
    days = other.duration_days or 1
    if days > 1:
        when += f" ({days} days)"
    name = getattr(other.patient, "patient_name", "") or f"Request #{other.id}"
    return f"{name} - {when}"

