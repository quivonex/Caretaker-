from rest_framework.exceptions import ValidationError

from .params import read_id


def paginate(request, queryset):
    """Return (rows, total) when a page was requested.

    Existing clients do not send ``page``.  In that case the complete
    queryset is returned, preserving the old response shape.
    """
    data = request.data
    page_value = data.get("page") if hasattr(data, "get") else None
    if page_value in (None, ""):
        page_value = request.query_params.get("page")
    if page_value in (None, ""):
        return queryset, queryset.count()

    page = read_id({"page": page_value}, "page")
    size_value = data.get("page_size") if hasattr(data, "get") else None
    if size_value in (None, ""):
        size_value = request.query_params.get("page_size")
    size = read_id({"page_size": size_value or 50}, "page_size")
    if size > 200:
        raise ValidationError({"page_size": ["At most 200 rows are allowed."]})

    total = queryset.count()
    start = (page - 1) * size
    return queryset[start:start + size], total
