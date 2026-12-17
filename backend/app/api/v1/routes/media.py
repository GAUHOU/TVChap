import re
from typing import Annotated

from fastapi import APIRouter, Depends, File, HTTPException, UploadFile, status
from fastapi.responses import Response
from minio.error import S3Error
from pydantic import BaseModel, ConfigDict
from starlette.concurrency import run_in_threadpool

from app.api.dependencies import require_admin
from app.core.config import settings
from app.core.object_storage import (
    MAX_CHANNEL_LOGO_BYTES,
    InvalidLogoImage,
    delete_channel_logo,
    put_channel_logo,
    read_channel_logo,
    normalize_channel_logo,
)
from app.models.identity import User

router = APIRouter(tags=["media"])
AdminDep = Annotated[User, Depends(require_admin)]
LOGO_NAME_PATTERN = re.compile(r"^[a-f0-9]{32}\.(?:png|jpg|webp)$")


class ChannelLogoRead(BaseModel):
    model_config = ConfigDict(extra="forbid")

    logo_url: str
    object_key: str


@router.post(
    "/admin/catalog/channel-logos",
    response_model=ChannelLogoRead,
    status_code=status.HTTP_201_CREATED,
)
async def upload_channel_logo(_: AdminDep, file: UploadFile = File(...)) -> ChannelLogoRead:
    contents = bytearray()
    try:
        while chunk := await file.read(64 * 1024):
            contents.extend(chunk)
            if len(contents) > MAX_CHANNEL_LOGO_BYTES:
                raise HTTPException(status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE, detail="Le logo doit faire 10 Mo maximum.")
    finally:
        await file.close()
    if not contents:
        raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_CONTENT, detail="Sélectionnez une image non vide.")

    try:
        normalized, extension, content_type = await run_in_threadpool(normalize_channel_logo, bytes(contents))
        object_name = await run_in_threadpool(put_channel_logo, normalized, extension, content_type)
    except InvalidLogoImage as error:
        raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_CONTENT, detail=str(error)) from error
    except (S3Error, OSError, ValueError) as error:
        raise HTTPException(status_code=status.HTTP_503_SERVICE_UNAVAILABLE, detail="Le stockage MinIO est indisponible.") from error

    object_key = object_name.rsplit("/", 1)[-1]
    return ChannelLogoRead(
        logo_url=f"{settings.public_api_url.rstrip('/')}/media/channel-logos/{object_key}",
        object_key=object_key,
    )


@router.delete("/admin/catalog/channel-logos/{object_key}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_uploaded_channel_logo(object_key: str, _: AdminDep) -> Response:
    if not LOGO_NAME_PATTERN.fullmatch(object_key):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Logo introuvable")
    try:
        await run_in_threadpool(delete_channel_logo, f"channel-logos/{object_key}")
    except S3Error as error:
        if error.code in {"NoSuchKey", "NoSuchBucket"}:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Logo introuvable") from error
        raise HTTPException(status_code=status.HTTP_503_SERVICE_UNAVAILABLE, detail="Le stockage MinIO est indisponible.") from error
    except (OSError, ValueError) as error:
        raise HTTPException(status_code=status.HTTP_503_SERVICE_UNAVAILABLE, detail="Le stockage MinIO est indisponible.") from error
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.get("/media/channel-logos/{object_key}")
async def get_channel_logo(object_key: str) -> Response:
    if not LOGO_NAME_PATTERN.fullmatch(object_key):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Logo introuvable")
    try:
        contents, content_type = await run_in_threadpool(read_channel_logo, f"channel-logos/{object_key}")
    except S3Error as error:
        if error.code in {"NoSuchKey", "NoSuchBucket"}:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Logo introuvable") from error
        raise HTTPException(status_code=status.HTTP_503_SERVICE_UNAVAILABLE, detail="Le stockage MinIO est indisponible.") from error
    except (OSError, ValueError) as error:
        raise HTTPException(status_code=status.HTTP_503_SERVICE_UNAVAILABLE, detail="Le stockage MinIO est indisponible.") from error
    return Response(
        content=contents,
        media_type=content_type,
        headers={"Cache-Control": "public, max-age=31536000, immutable", "X-Content-Type-Options": "nosniff"},
    )
