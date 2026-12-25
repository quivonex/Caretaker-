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
