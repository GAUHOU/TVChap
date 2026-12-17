from datetime import UTC, datetime
from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Response, status
from sqlalchemy import delete, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.api.dependencies import get_current_user
from app.db.session import get_session
from app.models import Channel, Country
from app.models.identity import User
from app.models.membership import Subscription, SubscriptionPlan
from app.models.payments import PaymentMethod, PaymentTransaction
from app.models.platform import DeviceRegistration, Favorite, Notification, WatchHistory
from app.schemas.auth import UserProfileUpdate, UserRead
from app.schemas.catalog import ChannelRead
from app.schemas.membership import WatchHistoryRead

router = APIRouter(prefix="/users/me", tags=["user account"])
SessionDep = Annotated[AsyncSession, Depends(get_session)]
CurrentUserDep = Annotated[User, Depends(get_current_user)]


@router.patch("/profile", response_model=UserRead)
async def update_profile(
    payload: UserProfileUpdate,
    current_user: CurrentUserDep,
    session: SessionDep,
) -> User:
    changes = payload.model_dump(exclude_unset=True)
    if "email" in changes:
        if changes["email"] is None:
            raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail="Email cannot be empty")
        changes["email"] = str(changes["email"]).lower()
    if "preferred_country_id" in changes and changes["preferred_country_id"] is not None:
        country = await session.scalar(
            select(Country).where(Country.id == changes["preferred_country_id"], Country.is_active.is_(True))
        )
        if country is None:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Active country not found")
    for field, value in changes.items():
        setattr(current_user, field, value)
    try:
        await session.commit()
    except IntegrityError:
        await session.rollback()
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Email or phone number already belongs to another account") from None
    await session.refresh(current_user)
    return current_user


@router.get("/payments")
async def list_my_payments(current_user: CurrentUserDep, session: SessionDep) -> list[dict]:
    result = await session.execute(
        select(PaymentTransaction, PaymentMethod.display_name, SubscriptionPlan.name)
        .join(PaymentMethod, PaymentMethod.id == PaymentTransaction.payment_method_id)
        .outerjoin(Subscription, Subscription.id == PaymentTransaction.subscription_id)
        .outerjoin(SubscriptionPlan, SubscriptionPlan.id == Subscription.plan_id)
        .where(PaymentTransaction.user_id == current_user.id)
        .order_by(PaymentTransaction.created_at.desc())
    )
    return [
        {
            "id": transaction.id,
            "provider_code": transaction.provider_code,
            "payment_method": method_name,
            "plan_name": plan_name,
            "status": transaction.status.value,
            "amount": transaction.amount,
            "currency": transaction.currency,
            "created_at": transaction.created_at,
            "confirmed_at": transaction.confirmed_at,
        }
        for transaction, method_name, plan_name in result.all()
    ]


@router.get("/devices")
async def list_my_devices(current_user: CurrentUserDep, session: SessionDep) -> list[dict]:
    result = await session.scalars(
        select(DeviceRegistration)
        .where(DeviceRegistration.user_id == current_user.id)
        .order_by(DeviceRegistration.last_seen_at.desc())
    )
    return [
        {
            "id": device.id,
            "platform": device.platform,
            "is_active": device.is_active,
            "last_seen_at": device.last_seen_at,
        }
        for device in result.all()
    ]


@router.get("/notifications")
async def list_my_notifications(current_user: CurrentUserDep, session: SessionDep) -> list[dict]:
    result = await session.scalars(
        select(Notification)
        .where(Notification.user_id == current_user.id)
        .order_by(Notification.created_at.desc())
        .limit(100)
    )
    return [
        {
            "id": notification.id,
            "kind": notification.kind,
            "title": notification.title,
            "body": notification.body,
            "created_at": notification.created_at,
            "read_at": notification.read_at,
        }
        for notification in result.all()
    ]


@router.patch("/notifications/{notification_id}/read", status_code=status.HTTP_204_NO_CONTENT)
async def mark_notification_read(
    notification_id: UUID,
    current_user: CurrentUserDep,
    session: SessionDep,
) -> Response:
    notification = await session.scalar(
        select(Notification).where(
            Notification.id == notification_id,
            Notification.user_id == current_user.id,
        )
    )
    if notification is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Notification not found")
    if notification.read_at is None:
        notification.read_at = datetime.now(UTC)
        await session.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.post("/deletion-request", status_code=status.HTTP_202_ACCEPTED)
async def request_account_deletion(current_user: CurrentUserDep, session: SessionDep) -> dict[str, str]:
    if current_user.deletion_requested_at is None:
        current_user.deletion_requested_at = datetime.now(UTC)
        await session.commit()
    return {"status": "requested", "message": "Account deletion request received"}


@router.get("/favorites", response_model=list[ChannelRead])
async def list_favorites(current_user: CurrentUserDep, session: SessionDep) -> list[Channel]:
    result = await session.scalars(
        select(Channel)
        .join(Favorite, Favorite.channel_id == Channel.id)
        .join(Channel.country)
        .options(selectinload(Channel.country), selectinload(Channel.categories))
        .where(
            Favorite.user_id == current_user.id,
            Channel.is_active.is_(True),
            Country.is_active.is_(True),
        )
        .order_by(Favorite.created_at.desc())
    )
    return list(result.unique().all())


@router.put("/favorites/{channel_id}", response_model=ChannelRead)
async def add_favorite(
    channel_id: UUID,
    current_user: CurrentUserDep,
    session: SessionDep,
) -> Channel:
    channel = await session.scalar(
        select(Channel)
        .join(Channel.country)
        .options(selectinload(Channel.country), selectinload(Channel.categories))
        .where(Channel.id == channel_id, Channel.is_active.is_(True), Country.is_active.is_(True))
    )
    if channel is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Channel not found")
    favorite = await session.get(Favorite, {"user_id": current_user.id, "channel_id": channel_id})
    if favorite is None:
        session.add(Favorite(user_id=current_user.id, channel_id=channel_id))
        try:
            await session.commit()
        except IntegrityError:
            await session.rollback()
    return channel


@router.delete("/favorites/{channel_id}", status_code=status.HTTP_204_NO_CONTENT)
async def remove_favorite(channel_id: UUID, current_user: CurrentUserDep, session: SessionDep) -> Response:
    await session.execute(
        delete(Favorite).where(Favorite.user_id == current_user.id, Favorite.channel_id == channel_id)
    )
    await session.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.get("/history", response_model=list[WatchHistoryRead])
async def list_watch_history(
    current_user: CurrentUserDep,
    session: SessionDep,
    limit: int = 50,
    offset: int = 0,
) -> list[WatchHistory]:
    limit = min(max(limit, 1), 100)
    offset = max(offset, 0)
    result = await session.scalars(
        select(WatchHistory)
        .join(WatchHistory.channel)
        .join(Channel.country)
        .options(selectinload(WatchHistory.channel).selectinload(Channel.country), selectinload(WatchHistory.channel).selectinload(Channel.categories))
        .where(WatchHistory.user_id == current_user.id, Channel.is_active.is_(True), Country.is_active.is_(True))
        .order_by(WatchHistory.started_at.desc())
        .offset(offset)
        .limit(limit)
    )
    return list(result.unique().all())


@router.delete("/history", status_code=status.HTTP_204_NO_CONTENT)
async def clear_watch_history(current_user: CurrentUserDep, session: SessionDep) -> Response:
    await session.execute(delete(WatchHistory).where(WatchHistory.user_id == current_user.id))
    await session.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)
