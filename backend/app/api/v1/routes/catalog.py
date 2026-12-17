from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.db.session import get_session
from app.models import Category, Channel, Country, Program
from app.models.catalog import channel_categories
from app.schemas.catalog import CategoryRead, ChannelRead, CountryRead, ProgramRead

router = APIRouter(prefix="/catalog", tags=["catalog"])


@router.get("/programs", response_model=list[ProgramRead], summary="Liste les programmes actifs")
async def list_programs(
    country: str | None = Query(default=None, min_length=2, max_length=2, description="Code pays ISO 3166-1 alpha-2"),
    session: AsyncSession = Depends(get_session),
) -> list[Program]:
    statement = (
        select(Program)
        .join(Program.channel)
        .join(Channel.country)
        .options(selectinload(Program.channel))
        .where(Program.is_active.is_(True), Channel.is_active.is_(True), Country.is_active.is_(True))
    )
    if country:
        statement = statement.where(Country.code == country.upper())
    result = await session.scalars(statement.order_by(Program.title))
    return list(result.all())


@router.get("/countries", response_model=list[CountryRead], summary="Liste les pays actifs")
async def list_countries(session: AsyncSession = Depends(get_session)) -> list[Country]:
    result = await session.scalars(
        select(Country).where(Country.is_active.is_(True)).order_by(Country.name)
    )
    return list(result.all())


@router.get("/categories", response_model=list[CategoryRead], summary="Liste les catégories")
async def list_categories(
    country: str | None = Query(default=None, min_length=2, max_length=2, description="Code pays ISO 3166-1 alpha-2"),
    session: AsyncSession = Depends(get_session),
) -> list[Category]:
    statement = select(Category).where(Category.is_active.is_(True))
    if country:
        statement = (
            statement.join(channel_categories, channel_categories.c.category_id == Category.id)
            .join(Channel, Channel.id == channel_categories.c.channel_id)
            .join(Country, Country.id == Channel.country_id)
            .where(Country.code == country.upper(), Country.is_active.is_(True), Channel.is_active.is_(True))
            .distinct()
        )
    result = await session.scalars(statement.order_by(Category.sort_order, Category.name))
    return list(result.all())


@router.get("/channels", response_model=list[ChannelRead], summary="Recherche des chaînes actives")
async def list_channels(
    country: str | None = Query(default=None, min_length=2, max_length=2, description="Code pays ISO 3166-1 alpha-2"),
    category: str | None = Query(default=None, min_length=1, max_length=120),
    free_only: bool = False,
    search: str | None = Query(default=None, min_length=1, max_length=160),
    limit: int = Query(default=50, ge=1, le=100),
    offset: int = Query(default=0, ge=0),
    session: AsyncSession = Depends(get_session),
) -> list[Channel]:
    statement = (
        select(Channel)
        .join(Channel.country)
        .options(selectinload(Channel.country), selectinload(Channel.categories))
        .where(Channel.is_active.is_(True), Country.is_active.is_(True))
    )
    if country:
        statement = statement.where(Country.code == country.upper())
    if category:
        statement = statement.join(Channel.categories).where(Category.slug == category, Category.is_active.is_(True))
    if free_only:
        statement = statement.where(Channel.is_free.is_(True))
    if search:
        statement = statement.where(Channel.name.ilike(f"%{search.strip()}%"))
    statement = statement.order_by(Country.name, Channel.name).offset(offset).limit(limit)
    result = await session.scalars(statement)
    return list(result.unique().all())


@router.get("/channels/{country_code}/{slug}", response_model=ChannelRead, summary="Récupère une chaîne")
async def get_channel(
    country_code: str,
    slug: str,
    session: AsyncSession = Depends(get_session),
) -> Channel:
    statement = (
        select(Channel)
        .join(Channel.country)
        .options(selectinload(Channel.country), selectinload(Channel.categories))
        .where(
            Channel.slug == slug,
            Channel.is_active.is_(True),
            Country.code == country_code.upper(),
            Country.is_active.is_(True),
        )
    )
    channel = await session.scalar(statement)
    if channel is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Channel not found")
    return channel
