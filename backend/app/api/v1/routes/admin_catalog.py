from typing import Annotated
import logging
from uuid import UUID, uuid4

from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.responses import Response
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.api.dependencies import require_admin
from app.core.security import decrypt_stream_url, encrypt_stream_url
from app.db.session import get_session
from app.models import Category, Channel, Country, Program, VideoSource
from app.models.identity import User
from app.schemas.catalog import (
    CategoryCreate,
    CategoryPatch,
    CategoryRead,
    AdminCountryRead,
    AdminChannelRead,
    ChannelCreate,
    ChannelPatch,
    ChannelRead,
    CountryCreate,
    CountryRead,
    ProgramCreate,
    ProgramPatch,
    ProgramRead,
)

router = APIRouter(prefix="/admin/catalog", tags=["catalog administration"])
MIN_ACTIVE_FREE_CHANNELS_FOR_COUNTRY = 2
MAX_ACTIVE_FREE_CHANNELS_PER_COUNTRY = 5
logger = logging.getLogger(__name__)
AdminDep = Annotated[User, Depends(require_admin)]
SessionDep = Annotated[AsyncSession, Depends(get_session)]


async def admin_channel_read(session: AsyncSession, channel_id: UUID) -> dict:
    channel = await session.scalar(
        select(Channel)
        .options(selectinload(Channel.country), selectinload(Channel.categories))
        .where(Channel.id == channel_id)
    )
    if channel is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Channel not found")
    source = await session.scalar(
        select(VideoSource).where(VideoSource.channel_id == channel_id, VideoSource.is_primary.is_(True))
    )
    values = ChannelRead.model_validate(channel).model_dump()
    values["stream_url"] = decrypt_stream_url(source.url_ciphertext) if source else None
    values["stream_protocol"] = source.protocol if source else None
    return values


def integrity_constraint_name(error: IntegrityError) -> str | None:
    current_error = error.orig
    while current_error is not None:
        name = getattr(current_error, "constraint_name", None)
        name = name or getattr(getattr(current_error, "diag", None), "constraint_name", None)
        if name:
            return name
        current_error = current_error.__cause__
    return None


@router.get("/countries", response_model=list[AdminCountryRead])
async def admin_list_countries(_: AdminDep, session: SessionDep) -> list[dict]:
    result = await session.scalars(select(Country).order_by(Country.sort_order, Country.name))
    countries = list(result.all())
    count_rows = await session.execute(
        select(Channel.country_id, func.count(Channel.id))
        .where(
            Channel.is_active.is_(True),
            Channel.is_free.is_(True),
        )
        .group_by(Channel.country_id)
    )
    counts = dict(count_rows.all())
    return [
        {
            **CountryRead.model_validate(country).model_dump(),
            "active_free_channels": counts.get(country.id, 0),
        }
        for country in countries
    ]


@router.get("/categories", response_model=list[CategoryRead])
async def admin_list_categories(_: AdminDep, session: SessionDep) -> list[Category]:
    result = await session.scalars(select(Category).order_by(Category.sort_order, Category.name))
    return list(result.all())


@router.get("/programs", response_model=list[ProgramRead])
async def admin_list_programs(_: AdminDep, session: SessionDep) -> list[Program]:
    result = await session.scalars(
        select(Program)
        .options(selectinload(Program.channel))
        .order_by(Program.title)
    )
    return list(result.all())


@router.post("/programs", response_model=ProgramRead, status_code=status.HTTP_201_CREATED)
async def create_program(payload: ProgramCreate, _: AdminDep, session: SessionDep) -> Program:
    channel = await session.get(Channel, payload.channel_id)
    if channel is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Channel not found")
    program = Program(**payload.model_dump())
    session.add(program)
    await session.commit()
    return await session.scalar(
        select(Program).options(selectinload(Program.channel)).where(Program.id == program.id)
    )


@router.patch("/programs/{program_id}", response_model=ProgramRead)
async def patch_program(
    program_id: UUID,
    payload: ProgramPatch,
    _: AdminDep,
    session: SessionDep,
) -> Program:
    program = await session.get(Program, program_id)
    if program is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Program not found")
    changes = payload.model_dump(exclude_unset=True)
    if "channel_id" in changes and await session.get(Channel, changes["channel_id"]) is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Channel not found")
    for field, value in changes.items():
        setattr(program, field, value)
    await session.commit()
    return await session.scalar(
        select(Program).options(selectinload(Program.channel)).where(Program.id == program.id)
    )


@router.delete("/programs/{program_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_program(program_id: UUID, _: AdminDep, session: SessionDep) -> Response:
    program = await session.get(Program, program_id)
    if program is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Program not found")
    await session.delete(program)
    await session.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


async def active_free_channel_count(session: AsyncSession, country_id: UUID) -> int:
    count = await session.scalar(
        select(func.count(Channel.id)).where(
            Channel.country_id == country_id,
            Channel.is_active.is_(True),
            Channel.is_free.is_(True),
        )
    )
    return int(count or 0)


@router.post("/countries", response_model=CountryRead, status_code=status.HTTP_201_CREATED)
async def create_country(payload: CountryCreate, _: AdminDep, session: SessionDep) -> Country:
    if payload.is_active:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
            detail="Créez le pays inactif, configurez au moins deux chaînes gratuites actives, puis activez-le.",
        )
    country = Country(**payload.model_dump())
    session.add(country)
    try:
        await session.commit()
    except IntegrityError:
        await session.rollback()
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Country code or slug already exists") from None
    await session.refresh(country)
    return country


@router.post("/categories", response_model=CategoryRead, status_code=status.HTTP_201_CREATED)
async def create_category(payload: CategoryCreate, _: AdminDep, session: SessionDep) -> Category:
    category = Category(**payload.model_dump())
    session.add(category)
    try:
        await session.commit()
    except IntegrityError:
        await session.rollback()
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Category slug already exists") from None
    await session.refresh(category)
    return category


@router.patch("/categories/{category_id}", response_model=CategoryRead)
async def patch_category(
    category_id: UUID,
    payload: CategoryPatch,
    _: AdminDep,
    session: SessionDep,
) -> Category:
    category = await session.get(Category, category_id)
    if category is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Category not found")
    for field, value in payload.model_dump(exclude_unset=True).items():
        setattr(category, field, value)
    try:
        await session.commit()
    except IntegrityError:
        await session.rollback()
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Category slug already exists") from None
    await session.refresh(category)
    return category


@router.delete("/categories/{category_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_category(category_id: UUID, _: AdminDep, session: SessionDep) -> Response:
    category = await session.get(Category, category_id)
    if category is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Category not found")
    await session.delete(category)
    await session.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.post("/channels", response_model=AdminChannelRead, status_code=status.HTTP_201_CREATED)
async def create_channel(payload: ChannelCreate, _: AdminDep, session: SessionDep) -> Channel:
    country = await session.get(Country, payload.country_id)
    if country is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Country not found")
    if country.is_active and payload.is_active and payload.is_free:
        free_count = await active_free_channel_count(session, country.id)
        if free_count >= MAX_ACTIVE_FREE_CHANNELS_PER_COUNTRY:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Ce pays a déjà ses cinq chaînes gratuites actives.",
            )
    categories = []
    if payload.category_ids:
        result = await session.scalars(
            select(Category).where(Category.id.in_(payload.category_ids), Category.is_active.is_(True))
        )
        categories = list(result.all())
        if len(categories) != len(set(payload.category_ids)):
            raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_CONTENT, detail="One or more categories are unavailable")
    existing_channel = await session.scalar(
        select(Channel.id).where(Channel.country_id == country.id, Channel.slug == payload.slug)
    )
    if existing_channel is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Une chaîne avec cet identifiant URL existe déjà pour ce pays.",
        )

    values = payload.model_dump(exclude={"category_ids", "stream_url", "stream_protocol"})
    channel_id = uuid4()
    channel = Channel(id=channel_id, **values, categories=categories)
    session.add(channel)
    try:
        # Flush the parent row first; VideoSource has no ORM relationship to
        # Channel, so adding both objects together does not order their INSERTs.
        await session.flush()
        session.add(
            VideoSource(
                channel_id=channel_id,
                name=f"{channel.name} — source principale",
                protocol=payload.stream_protocol,
                url_ciphertext=encrypt_stream_url(str(payload.stream_url)),
                is_primary=True,
                is_active=True,
            )
        )
        await session.commit()
    except IntegrityError as error:
        await session.rollback()
        constraint_name = integrity_constraint_name(error)
        if constraint_name == "uq_channels_country_slug":
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Une chaîne avec cet identifiant URL existe déjà pour ce pays.",
            ) from None
        logger.exception("Channel creation failed on database constraint %s", constraint_name)
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Une erreur de base de données empêche la création de la chaîne.",
        ) from None
    return await admin_channel_read(session, channel.id)


@router.patch("/channels/{channel_id}", response_model=AdminChannelRead)
async def update_channel(
    channel_id: UUID,
    payload: ChannelPatch,
    _: AdminDep,
    session: SessionDep,
) -> Channel:
    channel = await session.scalar(
        select(Channel)
        .options(selectinload(Channel.country), selectinload(Channel.categories))
        .where(Channel.id == channel_id)
    )
    if channel is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Channel not found")

    changes = payload.model_dump(exclude_unset=True)
    non_nullable_fields = {"country_id", "name", "slug", "is_free", "stream_protocol", "stream_url", "category_ids", "banner_urls", "banner_descriptions"}
    if any(field in changes and changes[field] is None for field in non_nullable_fields):
        raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_CONTENT, detail="Un champ obligatoire ne peut pas être vide.")
    if not changes:
        return await admin_channel_read(session, channel.id)

    if "banner_urls" in changes:
        banner_urls = changes["banner_urls"]
        descriptions = changes.get("banner_descriptions")
        if descriptions is None:
            existing = channel.banner_descriptions or []
            changes["banner_descriptions"] = (existing + [""] * len(banner_urls))[:len(banner_urls)]
        elif len(descriptions) != len(banner_urls):
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
                detail="Chaque bannière doit avoir une description correspondante.",
            )
    elif "banner_descriptions" in changes and len(changes["banner_descriptions"]) != len(channel.banner_urls or []):
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
            detail="Chaque bannière doit avoir une description correspondante.",
        )

    target_country_id = changes.get("country_id", channel.country_id)
    target_country = channel.country
    if target_country_id != channel.country_id:
        target_country = await session.get(Country, target_country_id)
        if target_country is None:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Country not found")

    target_slug = changes.get("slug", channel.slug)
    duplicate_id = await session.scalar(
        select(Channel.id).where(
            Channel.country_id == target_country_id,
            Channel.slug == target_slug,
            Channel.id != channel.id,
        )
    )
    if duplicate_id is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Une chaîne avec cet identifiant URL existe déjà pour ce pays.",
        )

    target_is_free = changes.get("is_free", channel.is_free)
    if channel.is_active and target_is_free and (target_country_id != channel.country_id or not channel.is_free):
        if (
            target_country.is_active
            and await active_free_channel_count(session, target_country.id)
            >= MAX_ACTIVE_FREE_CHANNELS_PER_COUNTRY
        ):
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Ce pays a déjà ses cinq chaînes gratuites actives.",
            )

    category_ids = changes.pop("category_ids", None)
    if category_ids is not None:
        result = await session.scalars(select(Category).where(Category.id.in_(category_ids)))
        categories = list(result.all())
        if len(categories) != len(set(category_ids)):
            raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_CONTENT, detail="Une ou plusieurs catégories ne sont pas disponibles.")
        current_category_ids = {category.id for category in channel.categories}
        if any(not category.is_active and category.id not in current_category_ids for category in categories):
            raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_CONTENT, detail="Une catégorie inactive ne peut pas être ajoutée à une chaîne.")
        channel.categories = categories

    stream_url = changes.pop("stream_url", None)
    stream_protocol = changes.pop("stream_protocol", None)
    changes.pop("country_id", None)
    if target_country_id != channel.country_id:
        channel.country_id = target_country_id
    for field, value in changes.items():
        setattr(channel, field, value)

    if stream_url is not None or stream_protocol is not None:
        source = await session.scalar(
            select(VideoSource).where(VideoSource.channel_id == channel.id, VideoSource.is_primary.is_(True))
        )
        if source is None:
            if stream_url is None:
                raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_CONTENT, detail="Le lien du flux est requis pour créer une source vidéo.")
            source = VideoSource(
                channel_id=channel.id,
                name=f"{channel.name} — source principale",
                protocol=stream_protocol or "hls",
                url_ciphertext=encrypt_stream_url(str(stream_url)),
                is_primary=True,
                is_active=True,
            )
            session.add(source)
        else:
            if stream_url is not None:
                source.url_ciphertext = encrypt_stream_url(str(stream_url))
            if stream_protocol is not None:
                source.protocol = stream_protocol

    try:
        await session.commit()
    except IntegrityError as error:
        await session.rollback()
        constraint_name = integrity_constraint_name(error)
        if constraint_name == "uq_channels_country_slug":
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Une chaîne avec cet identifiant URL existe déjà pour ce pays.",
            ) from None
        logger.exception("Channel update failed on database constraint %s", constraint_name)
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Une erreur de base de données empêche la modification de la chaîne.",
        ) from None

    return await admin_channel_read(session, channel.id)


@router.delete("/channels/{channel_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_channel(channel_id: UUID, _: AdminDep, session: SessionDep) -> Response:
    channel = await session.get(Channel, channel_id)
    if channel is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Channel not found")
    try:
        await session.delete(channel)
        await session.commit()
    except IntegrityError as error:
        await session.rollback()
        constraint_name = integrity_constraint_name(error)
        if constraint_name and constraint_name.endswith("_fkey"):
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Cette chaîne est liée à des droits de diffusion ou à des historiques et ne peut pas être supprimée. Vous pouvez la désactiver.",
            ) from None
        logger.exception("Channel deletion failed on database constraint %s", constraint_name)
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Une erreur de base de données empêche la suppression de la chaîne.",
        ) from None
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.post("/channels/{channel_id}/activate", response_model=AdminChannelRead)
async def activate_channel(channel_id: UUID, _: AdminDep, session: SessionDep) -> Channel:
    channel = await session.scalar(
        select(Channel)
        .options(selectinload(Channel.country), selectinload(Channel.categories))
        .where(Channel.id == channel_id)
    )
    if channel is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Channel not found")
    if channel.is_free:
        free_count = await active_free_channel_count(session, channel.country_id)
        if free_count >= MAX_ACTIVE_FREE_CHANNELS_PER_COUNTRY:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Ce pays a déjà ses cinq chaînes gratuites actives.",
            )
    channel.is_active = True
    await session.commit()
    return await admin_channel_read(session, channel.id)


@router.post("/channels/{channel_id}/deactivate", response_model=AdminChannelRead)
async def deactivate_channel(channel_id: UUID, _: AdminDep, session: SessionDep) -> Channel:
    channel = await session.scalar(
        select(Channel)
        .options(selectinload(Channel.country), selectinload(Channel.categories))
        .where(Channel.id == channel_id)
    )
    if channel is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Channel not found")
    channel.is_active = False
    await session.commit()
    return await admin_channel_read(session, channel.id)


@router.post("/countries/{country_id}/activate", response_model=CountryRead)
async def activate_country(
    country_id: UUID,
    _: AdminDep,
    session: SessionDep,
) -> Country:
    country = await session.get(Country, country_id)
    if country is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Country not found")
    count = await active_free_channel_count(session, country.id)
    if count < MIN_ACTIVE_FREE_CHANNELS_FOR_COUNTRY:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
            detail=(
                "Pour activer ce pays, il faut au moins deux chaînes gratuites "
                f"actives. Nombre actuel : {count}."
            ),
        )
    country.is_active = True
    await session.commit()
    await session.refresh(country)
    return country


@router.post("/countries/{country_id}/deactivate", response_model=CountryRead)
async def deactivate_country(country_id: UUID, _: AdminDep, session: SessionDep) -> Country:
    country = await session.get(Country, country_id)
    if country is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Country not found")
    country.is_active = False
    await session.commit()
    await session.refresh(country)
    return country


@router.get("/channels", response_model=list[AdminChannelRead])
async def admin_list_channels(_: AdminDep, session: SessionDep) -> list[dict]:
    result = await session.scalars(
        select(Channel).options(selectinload(Channel.country), selectinload(Channel.categories)).order_by(Channel.name)
    )
    channels = list(result.unique().all())
    sources = await session.scalars(
        select(VideoSource).where(
            VideoSource.channel_id.in_([channel.id for channel in channels]),
            VideoSource.is_primary.is_(True),
        )
    ) if channels else []
    source_by_channel = {source.channel_id: source for source in sources}
    values = []
    for channel in channels:
        item = ChannelRead.model_validate(channel).model_dump()
        source = source_by_channel.get(channel.id)
        item["stream_url"] = decrypt_stream_url(source.url_ciphertext) if source else None
        item["stream_protocol"] = source.protocol if source else None
        values.append(item)
    return values
