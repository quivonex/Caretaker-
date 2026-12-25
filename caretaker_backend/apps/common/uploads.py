import os
from io import BytesIO

from PIL import Image


MAX_UPLOAD_BYTES = 10 * 1024 * 1024
DOCUMENT_TYPES = {"pdf", "jpg", "jpeg", "png", "webp"}
PHOTO_TYPES = {"jpg", "jpeg", "png", "webp"}


class UploadValidationError(Exception):
    pass


def validate_upload(upload, kind="document"):
    allowed = DOCUMENT_TYPES if kind == "document" else PHOTO_TYPES
    name = str(getattr(upload, "name", "") or "")
    extension = os.path.splitext(name)[1].lower().lstrip(".")
    if extension not in allowed:
        if kind == "document":
            message = "Allowed file types: PDF, JPG, PNG, WEBP."
        else:
            message = "Allowed photo types: JPG, PNG, WEBP."
        raise UploadValidationError(message)
    if getattr(upload, "size", 0) > MAX_UPLOAD_BYTES:
        raise UploadValidationError("File is too large. The maximum size is 10 MB.")

    try:
        upload.seek(0)
        if extension == "pdf":
            prefix = upload.read(5)
            if prefix != b"%PDF-":
                raise UploadValidationError("The file is not a valid PDF.")
        else:
            image = Image.open(upload)
            if image.format.lower() not in {"jpeg", "png", "webp"}:
                raise UploadValidationError("The file is not a valid image.")
            image.verify()
    except UploadValidationError:
        raise
    except Exception as exc:
        raise UploadValidationError("The file contents do not match the extension.") from exc
    finally:
        upload.seek(0)
    return upload


def strip_image_metadata(upload):
    """Turn the image upright and remove EXIF metadata."""
    from PIL import ImageOps

    upload.seek(0)
    image = Image.open(upload)
    image = ImageOps.exif_transpose(image)
    output = BytesIO()
    image_format = image.format or "JPEG"
    image.save(output, format=image_format)
    upload.seek(0)
    upload.truncate()
    upload.write(output.getvalue())
    upload.seek(0)
