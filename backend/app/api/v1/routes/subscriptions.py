from datetime import UTC, datetime
from typing import Annotated

from fastapi import APIRouter, Depends
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.api.dependencies import get_current_user
from app.db.session import get_session
from app.models.identity import User
from app.models.membership import Subscription, SubscriptionPlan, SubscriptionStatus
from app.schemas.membership import SubscriptionPlanRead, SubscriptionRead

router = APIRouter(prefix="/subscriptions", tags=["subscriptions"])


@router.get("/plans", response_model=list[SubscriptionPlanRead], summary="Liste les forfaits actifs")
async def list_plans(session: Annotated[AsyncSession, Depends(get_session)]) -> list[SubscriptionPlan]:
    result = await session.scalars(
        select(SubscriptionPlan)
        .where(SubscriptionPlan.is_active.is_(True))
        .order_by(SubscriptionPlan.sort_order, SubscriptionPlan.price_amount)
    )
    return list(result.all())


@router.get("/me", response_model=list[SubscriptionRead], summary="Consulte ses abonnements")
async def my_subscriptions(
    current_user: Annotated[User, Depends(get_current_user)],
    session: Annotated[AsyncSession, Depends(get_session)],
) -> list[Subscription]:
    result = await session.scalars(
        select(Subscription)
        .options(selectinload(Subscription.plan))
        .where(Subscription.user_id == current_user.id)
        .order_by(Subscription.created_at.desc())
    )
    now = datetime.now(UTC)
    subscriptions = list(result.unique().all())
    for subscription in subscriptions:
        if (
            subscription.status == SubscriptionStatus.ACTIVE
            and subscription.expires_at is not None
            and subscription.expires_at <= now
        ):
            subscription.status = SubscriptionStatus.EXPIRED
    if session.dirty:
        await session.commit()
    return subscriptions
