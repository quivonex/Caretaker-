from datetime import datetime, timedelta
from zoneinfo import ZoneInfo


KOLKATA = ZoneInfo("Asia/Kolkata")


def kolkata_day_bounds(day):
    start = datetime.combine(day, datetime.min.time(), tzinfo=KOLKATA)
    return start, start + timedelta(days=1)


def kolkata_date_range(first, last):
    start, _ = kolkata_day_bounds(first)
    _, end = kolkata_day_bounds(last)
    return start, end
