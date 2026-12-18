from datetime import UTC, datetime, timedelta
from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.dependencies import get_optional_current_user
from app.core.config import settings
from app.core.security import decrypt_stream_url
from app.db.session import get_session
from app.models import Channel, Country, VideoSource
from app.models.identity import User
from app.models.membership import Subscription, SubscriptionStatus, WatchSession
from app.models.platform import PlatformSetting, WatchHistory
from app.schemas.membership import (
    PlaybackAccessRead,
    WatchSessionAction,
    WatchSessionCreate,
    WatchSessionRead,
)

router = APIRouter(prefix="/playback", tags=["playback"])


async def configured_trial_duration(session: AsyncSession) -> int:
    setting = await session.get(PlatformSetting, "playback.trial_duration_seconds")
    value = setting.value.get("value") if setting is not None else settings.trial_duration_seconds
    return int(value)


async def active_stream(session: AsyncSession, channel_id: UUID) -> tuple[str, str]:
    source = await session.scalar(
        select(VideoSource).where(
            VideoSource.channel_id == channel_id,
            VideoSource.is_primary.is_(True),
            VideoSource.is_active.is_(True),
        )
    )
    if source is None:
        raise HTTPException(status_code=status.HTTP_503_SERVICE_UNAVAILABLE, detail="Aucun flux vidéo actif pour cette chaîne")
    return decrypt_stream_url(source.url_ciphertext), source.protocol


async def record_watch_history(db: AsyncSession, watch_session: WatchSession, ended_at: datetime) -> None:
    if watch_session.started_at is None or watch_session.user_id is None:
        return
    exists = await db.scalar(select(WatchHistory.id).where(WatchHistory.watch_session_id == watch_session.id))
    if exists is not None:
        return
    duration_seconds = max(0, int((ended_at - watch_session.started_at).total_seconds()))
    db.add(
        WatchHistory(
            user_id=watch_session.user_id,
            channel_id=watch_session.channel_id,
            watch_session_id=watch_session.id,
            started_at=watch_session.started_at,
            ended_at=ended_at,
            duration_seconds=duration_seconds,
        )
    )


def session_owner_filter(current_user: User | None, guest_id: UUID | None):
    if current_user is not None:
        return WatchSession.user_id == current_user.id
    if guest_id is not None:
        return WatchSession.guest_id == guest_id
    raise HTTPException(
        status_code=status.HTTP_400_BAD_REQUEST,
        detail="Guest identifier required",
    )


@router.post("/sessions", response_model=PlaybackAccessRead, status_code=status.HTTP_201_CREATED)
async def create_watch_session(
    payload: WatchSessionCreate,
    current_user: Annotated[User | None, Depends(get_optional_current_user)],
    session: Annotated[AsyncSession, Depends(get_session)],
) -> PlaybackAccessRead:
    if current_user is None and payload.guest_id is None:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Guest identifier required",
        )
    channel = await session.scalar(
        select(Channel)
        .join(Channel.country)
        .where(Channel.id == payload.channel_id, Channel.is_active.is_(True), Country.is_active.is_(True))
    )
    if channel is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Channel not found")
    stream_url, stream_protocol = await active_stream(session, channel.id)

    now = datetime.now(UTC)
    has_subscription = None
    if current_user is not None:
        has_subscription = await session.scalar(
            select(Subscription.id)
            .where(
                Subscription.user_id == current_user.id,
                Subscription.status == SubscriptionStatus.ACTIVE,
                Subscription.starts_at <= now,
                Subscription.expires_at > now,
            )
            .limit(1)
        )
    access_type = "free" if channel.is_free else "subscription" if has_subscription else "trial"
    previous_trial: WatchSession | None = None
    if access_type == "trial":
        owner_filter = (
            or_(
                WatchSession.user_id == current_user.id,
                WatchSession.guest_id == payload.guest_id,
            )
            if current_user is not None and payload.guest_id is not None
            else WatchSession.user_id == current_user.id
            if current_user is not None
            else WatchSession.guest_id == payload.guest_id
        )
        previous_trial = await session.scalar(
            select(WatchSession)
            .where(
                owner_filter,
                WatchSession.channel_id == channel.id,
                WatchSession.access_type == "trial",
                WatchSession.started_at.is_not(None),
            )
            .order_by(WatchSession.expires_at.desc().nullslast())
            .limit(1)
        )
    watch_session = WatchSession(
        user_id=current_user.id if current_user is not None else None,
        guest_id=payload.guest_id,
        channel_id=channel.id,
        access_type=access_type,
        started_at=now if previous_trial is not None else None,
        expires_at=(previous_trial.expires_at or now) if previous_trial is not None else None,
    )
    session.add(watch_session)
    await session.commit()
    await session.refresh(watch_session)

    if access_type == "trial":
        if previous_trial is None:
            message = "Session d'essai préparée. Le délai commence à la confirmation du démarrage vidéo."
            duration = await configured_trial_duration(session)
        else:
            duration = max(0, int(((previous_trial.expires_at or now) - now).total_seconds()))
            message = (
                "Votre période découverte pour cette chaîne est terminée."
                if duration == 0
                else "Votre période découverte reprend au temps restant."
            )
    elif access_type == "subscription":
        message = "Accès autorisé par votre abonnement actif."
        duration = None
    else:
        message = "Accès gratuit autorisé."
        duration = None
    return PlaybackAccessRead(
        session=WatchSessionRead.model_validate(watch_session),
        trial_duration_seconds=duration,
        message=message,
        stream_url=stream_url,
        stream_protocol=stream_protocol,
    )


@router.post("/sessions/{session_id}/start", response_model=PlaybackAccessRead)
async def start_watch_session(
    session_id: UUID,
    payload: WatchSessionAction,
    current_user: Annotated[User | None, Depends(get_optional_current_user)],
    db: Annotated[AsyncSession, Depends(get_session)],
) -> PlaybackAccessRead:
    watch_session = await db.scalar(
        select(WatchSession).where(
            WatchSession.id == session_id,
            session_owner_filter(current_user, payload.guest_id),
            WatchSession.ended_at.is_(None),
        )
    )
    if watch_session is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Playback session not found")
    now = datetime.now(UTC)
    channel = await db.scalar(
        select(Channel)
        .join(Channel.country)
        .where(
            Channel.id == watch_session.channel_id,
            Channel.is_active.is_(True),
            Country.is_active.is_(True),
        )
    )
    if channel is None:
        watch_session.ended_at = now
        await db.commit()
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Channel is no longer available")
    if watch_session.started_at is None:
        has_subscription = None
        if current_user is not None:
            has_subscription = await db.scalar(
                select(Subscription.id)
                .where(
                    Subscription.user_id == current_user.id,
                    Subscription.status == SubscriptionStatus.ACTIVE,
                    Subscription.starts_at <= now,
                    Subscription.expires_at > now,
                )
                .limit(1)
            )
        if channel.is_free:
            watch_session.access_type = "free"
        elif has_subscription:
            watch_session.access_type = "subscription"
        else:
            watch_session.access_type = "trial"
    elif watch_session.access_type == "subscription":
        if current_user is None:
            raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Subscription required")
        entitled = await db.scalar(
            select(Subscription.id)
            .where(
                Subscription.user_id == current_user.id,
                Subscription.status == SubscriptionStatus.ACTIVE,
                Subscription.starts_at <= now,
                Subscription.expires_at > now,
            )
            .limit(1)
        )
        if not entitled:
            raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Subscription has expired")
    if watch_session.started_at is None:
        watch_session.started_at = now
        if watch_session.access_type == "trial":
            watch_session.expires_at = now + timedelta(seconds=await configured_trial_duration(db))
        await db.commit()
        await db.refresh(watch_session)
    stream_url, stream_protocol = await active_stream(db, watch_session.channel_id)
    remaining = None
    message = "Lecture démarrée."
    if watch_session.access_type == "trial" and watch_session.expires_at is not None:
        remaining = max(0, int((watch_session.expires_at - now).total_seconds()))
        message = "Essai gratuit en cours."
    return PlaybackAccessRead(
        session=WatchSessionRead.model_validate(watch_session),
        trial_duration_seconds=remaining,
        message=message,
        stream_url=stream_url,
        stream_protocol=stream_protocol,
    )


@router.post("/sessions/{session_id}/heartbeat", response_model=PlaybackAccessRead)
async def playback_heartbeat(
    session_id: UUID,
    payload: WatchSessionAction,
    current_user: Annotated[User | None, Depends(get_optional_current_user)],
    db: Annotated[AsyncSession, Depends(get_session)],
) -> PlaybackAccessRead:
    now = datetime.now(UTC)
    watch_session = await db.scalar(
        select(WatchSession).where(
            WatchSession.id == session_id,
            session_owner_filter(current_user, payload.guest_id),
            WatchSession.ended_at.is_(None),
            WatchSession.started_at.is_not(None),
        )
    )
    if watch_session is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Playback session not found")
    if watch_session.access_type == "subscription":
        if current_user is None:
            raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Subscription required")
        entitled = await db.scalar(
            select(Subscription.id)
            .where(
                Subscription.user_id == current_user.id,
                Subscription.status == SubscriptionStatus.ACTIVE,
                Subscription.starts_at <= now,
                Subscription.expires_at > now,
            )
            .limit(1)
        )
        if not entitled:
            watch_session.ended_at = now
            await record_watch_history(db, watch_session, now)
            await db.commit()
            raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Subscription has expired")
    remaining = None
    if watch_session.access_type == "trial" and watch_session.expires_at is not None:
        remaining = max(0, int((watch_session.expires_at - now).total_seconds()))
    stream_url, stream_protocol = await active_stream(db, watch_session.channel_id)
    return PlaybackAccessRead(
        session=WatchSessionRead.model_validate(watch_session),
        trial_duration_seconds=remaining,
        message="Accès autorisé.",
        stream_url=stream_url,
        stream_protocol=stream_protocol,
    )


@router.post("/sessions/{session_id}/end", response_model=WatchSessionRead)
async def end_watch_session(
    session_id: UUID,
    payload: WatchSessionAction,
    current_user: Annotated[User | None, Depends(get_optional_current_user)],
    db: Annotated[AsyncSession, Depends(get_session)],
) -> WatchSession:
    watch_session = await db.scalar(
        select(WatchSession).where(
            WatchSession.id == session_id,
            session_owner_filter(current_user, payload.guest_id),
        )
    )
    if watch_session is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Playback session not found")
    if watch_session.ended_at is None:
        ended_at = datetime.now(UTC)
        watch_session.ended_at = ended_at
        await record_watch_history(db, watch_session, ended_at)
        await db.commit()
        await db.refresh(watch_session)
    return watch_session
