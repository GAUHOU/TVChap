from functools import lru_cache
from io import BytesIO
from math import sqrt
from urllib.parse import urlsplit
from uuid import uuid4

from minio import Minio
from minio.error import S3Error
from PIL import Image, ImageOps, UnidentifiedImageError

from app.core.config import settings

MAX_CHANNEL_LOGO_BYTES = 10 * 1024 * 1024
MAX_CHANNEL_LOGO_PIXELS = 25_000_000
MAX_SOURCE_LOGO_PIXELS = 50_000_000
ALLOWED_IMAGE_FORMATS = {
    "PNG": ("png", "image/png"),
    "JPEG": ("jpg", "image/jpeg"),
    "WEBP": ("webp", "image/webp"),
}


class InvalidLogoImage(ValueError):
    pass


def normalize_channel_logo(data: bytes) -> tuple[bytes, str, str]:
    try:
        with Image.open(BytesIO(data)) as image:
            image_format = image.format or ""
            if image_format not in ALLOWED_IMAGE_FORMATS:
                raise InvalidLogoImage("Formats acceptés : PNG, JPEG et WebP.")
            width, height = image.size
            source_pixels = width * height
            if width < 1 or height < 1 or source_pixels > MAX_SOURCE_LOGO_PIXELS:
                raise InvalidLogoImage("La résolution source dépasse 50 mégapixels. Réduisez la résolution de l’image puis réessayez.")

            image.load()
            normalized = ImageOps.exif_transpose(image)
            if source_pixels > MAX_CHANNEL_LOGO_PIXELS:
                oriented_width, oriented_height = normalized.size
                scale = sqrt(MAX_CHANNEL_LOGO_PIXELS / (oriented_width * oriented_height))
                target_size = (max(1, int(oriented_width * scale)), max(1, int(oriented_height * scale)))
                normalized = normalized.resize(target_size, Image.Resampling.LANCZOS)
                if image_format == "JPEG" and normalized.mode not in {"RGB", "L"}:
                    normalized = normalized.convert("RGB")
                elif image_format == "PNG" and normalized.mode not in {"1", "L", "LA", "P", "RGB", "RGBA"}:
                    normalized = normalized.convert("RGBA")
                elif image_format == "WEBP" and normalized.mode not in {"RGB", "RGBA", "L"}:
                    normalized = normalized.convert("RGBA" if "A" in normalized.getbands() else "RGB")

                output = BytesIO()
                save_options: dict[str, object] = {"optimize": True}
                if image_format == "JPEG":
                    save_options["quality"] = 90
                elif image_format == "WEBP":
                    save_options.update(quality=90, method=6)
                normalized.save(output, format=image_format, **save_options)
                data = output.getvalue()
                if len(data) > MAX_CHANNEL_LOGO_BYTES:
                    raise InvalidLogoImage("L’image redimensionnée dépasse la limite de 10 Mo.")
    except Image.DecompressionBombError as exc:
        raise InvalidLogoImage("La résolution source est trop élevée pour être traitée. Réduisez-la à 50 mégapixels maximum.") from exc
    except (UnidentifiedImageError, OSError, SyntaxError, ValueError) as exc:
        if isinstance(exc, InvalidLogoImage):
            raise
        raise InvalidLogoImage("Le fichier sélectionné n’est pas une image valide.") from exc
    extension, content_type = ALLOWED_IMAGE_FORMATS[image_format]
    return data, extension, content_type


@lru_cache(maxsize=1)
def minio_client() -> Minio:
    endpoint_url = urlsplit(settings.minio_endpoint)
    if endpoint_url.scheme not in {"http", "https"} or not endpoint_url.hostname:
        raise ValueError("MINIO_ENDPOINT doit être une URL HTTP ou HTTPS valide.")
    if not settings.minio_access_key or not settings.minio_secret_key:
        raise ValueError("MINIO_ACCESS_KEY et MINIO_SECRET_KEY doivent être configurés.")
    endpoint = endpoint_url.netloc
    return Minio(
        endpoint,
        access_key=settings.minio_access_key,
        secret_key=settings.minio_secret_key,
        secure=endpoint_url.scheme == "https",
    )


def put_channel_logo(data: bytes, extension: str, content_type: str) -> str:
    return put_channel_banner_object("channel-logos", data, extension, content_type)


def put_channel_banner(data: bytes, extension: str, content_type: str) -> str:
    return put_channel_banner_object("channel-banners", data, extension, content_type)


def put_program_image(data: bytes, extension: str, content_type: str) -> str:
    return put_channel_banner_object("program-images", data, extension, content_type)


def put_channel_banner_object(folder: str, data: bytes, extension: str, content_type: str) -> str:
    client = minio_client()
    bucket = settings.minio_bucket
    if not client.bucket_exists(bucket):
        try:
            client.make_bucket(bucket)
        except S3Error as error:
            # Another API worker may have created the bucket at the same time.
            if error.code != "BucketAlreadyOwnedByYou":
                raise
    object_name = f"{folder}/{uuid4().hex}.{extension}"
    client.put_object(
        bucket,
        object_name,
        BytesIO(data),
        length=len(data),
        content_type=content_type,
        metadata={"Cache-Control": "public, max-age=31536000, immutable"},
    )
    return object_name


def delete_channel_logo(object_name: str) -> None:
    minio_client().remove_object(settings.minio_bucket, object_name)


def delete_channel_banner(object_name: str) -> None:
    minio_client().remove_object(settings.minio_bucket, object_name)


def delete_program_image(object_name: str) -> None:
    minio_client().remove_object(settings.minio_bucket, object_name)


def read_channel_logo(object_name: str) -> tuple[bytes, str]:
    return read_channel_banner_object(object_name)


def read_channel_banner(object_name: str) -> tuple[bytes, str]:
    return read_channel_banner_object(object_name)


def read_program_image(object_name: str) -> tuple[bytes, str]:
    return read_channel_banner_object(object_name)


def read_channel_banner_object(object_name: str) -> tuple[bytes, str]:
    response = minio_client().get_object(settings.minio_bucket, object_name)
    try:
        data = response.read(MAX_CHANNEL_LOGO_BYTES + 1)
    finally:
        response.close()
        response.release_conn()
    if len(data) > MAX_CHANNEL_LOGO_BYTES:
        raise ValueError("L’image stockée dépasse la taille autorisée.")
    normalized, _, content_type = normalize_channel_logo(data)
    return normalized, content_type
