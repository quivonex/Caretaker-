from pathlib import Path

from django.conf import settings
from django.core import signing
from django.http import FileResponse, HttpResponse

from apps.common.media import MEDIA_MAX_AGE, MEDIA_SIGNING_SALT


def media_view(request, path):
    token = request.GET.get("token", "")
    try:
        signed_path = signing.TimestampSigner(
            salt=MEDIA_SIGNING_SALT
        ).unsign(token, max_age=MEDIA_MAX_AGE)
    except signing.BadSignature:
        return HttpResponse("This media link is invalid or has expired.",
                            status=403, content_type="text/plain")

    root = Path(settings.MEDIA_ROOT).resolve()
    target = (root / signed_path).resolve()
    try:
        target.relative_to(root)
    except ValueError:
        return HttpResponse("Invalid media path.", status=403,
                            content_type="text/plain")
    if signed_path != path or not target.is_file():
        return HttpResponse("Media not found.", status=404,
                            content_type="text/plain")

    response = FileResponse(target.open("rb"))
    response["X-Content-Type-Options"] = "nosniff"
    mime = response.get("Content-Type", "")
    if not (mime.startswith("image/") or mime == "application/pdf"):
        response["Content-Disposition"] = f'attachment; filename="{target.name}"'
    return response
