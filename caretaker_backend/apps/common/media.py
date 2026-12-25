from urllib.parse import quote

from django.conf import settings
from django.core import signing


MEDIA_SIGNING_SALT = "caretaker-media"
MEDIA_MAX_AGE = 12 * 60 * 60


def media_token(path):
    return signing.TimestampSigner(salt=MEDIA_SIGNING_SALT).sign(path)


def signed_media_url(url, path):
    if not url or not path:
        return url
    token = quote(media_token(path), safe="")
    separator = "&" if "?" in url else "?"
    return f"{url}{separator}token={token}"


def sign_file_data(data, instance, fields):
    for field in fields:
        file_obj = getattr(instance, field, None)
        if file_obj and data.get(field):
            data[field] = signed_media_url(data[field], file_obj.name)
    return data
