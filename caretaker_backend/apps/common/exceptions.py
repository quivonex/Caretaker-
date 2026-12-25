from rest_framework.views import exception_handler


def project_exception_handler(exc, context):
    response = exception_handler(exc, context)
    if response is None:
        return None

    detail = response.data
    if isinstance(detail, dict) and "detail" in detail:
        message = str(detail["detail"])
    elif isinstance(detail, dict):
        first = next(iter(detail.values()), "")
        if isinstance(first, list):
            first = first[0] if first else ""
        message = str(first)
        if message:
            message = f"{next(iter(detail))}: {message}"
    else:
        message = str(detail)

    result = {"success": False, "message": message or "Invalid request."}
    if response.status_code == 401 and isinstance(detail, dict) and "detail" in detail:
        result["detail"] = detail["detail"]
    response.data = result
    return response
