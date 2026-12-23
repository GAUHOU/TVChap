from datetime import UTC, datetime
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.api.dependencies import get_current_user
from app.db.session import get_session
from app.models.catalog import Country
from app.models.identity import User
from app.models.membership import Subscription, SubscriptionPlan, SubscriptionStatus
from app.models.payments import PaymentMethod, PaymentStatus, PaymentTransaction
from app.schemas.membership import SubscriptionCheckoutCreate, SubscriptionPlanRead, SubscriptionRead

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


@router.get("/payment-methods", summary="Liste les moyens de paiement actifs du pays du compte")
async def payment_methods(
    current_user: Annotated[User, Depends(get_current_user)],
    session: Annotated[AsyncSession, Depends(get_session)],
) -> list[dict]:
    if current_user.preferred_country_id is None:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Choisissez d’abord votre pays de résidence dans votre profil.")
    country = await session.get(Country, current_user.preferred_country_id)
    if country is None or not country.is_active:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Le pays de résidence de votre profil n’est pas actif.")
    result = await session.scalars(
        select(PaymentMethod)
        .where(PaymentMethod.country_id == country.id, PaymentMethod.is_active.is_(True))
        .order_by(PaymentMethod.sort_order, PaymentMethod.display_name)
    )
    return [
        {
            "id": method.id,
            "provider_code": method.provider_code,
            "display_name": method.display_name,
            "currency": method.currency,
            "public_configuration": method.public_configuration,
        }
        for method in result.all()
    ]


@router.post("/checkout", status_code=status.HTTP_201_CREATED, summary="Crée une demande de paiement en attente")
async def create_checkout(
    payload: SubscriptionCheckoutCreate,
    current_user: Annotated[User, Depends(get_current_user)],
    session: Annotated[AsyncSession, Depends(get_session)],
) -> dict:
    if current_user.preferred_country_id is None:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Choisissez d’abord votre pays de résidence dans votre profil.")
    country = await session.get(Country, current_user.preferred_country_id)
    if country is None or not country.is_active:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Le pays de résidence de votre profil n’est pas actif.")
    plan = await session.scalar(
        select(SubscriptionPlan).where(SubscriptionPlan.id == payload.plan_id, SubscriptionPlan.is_active.is_(True))
    )
    if plan is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Forfait actif introuvable.")
    method = await session.scalar(
        select(PaymentMethod).where(
            PaymentMethod.country_id == current_user.preferred_country_id,
            PaymentMethod.provider_code == payload.provider_code,
            PaymentMethod.is_active.is_(True),
        )
    )
    if method is None:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Ce moyen de paiement n’est pas configuré pour votre pays.")

    existing = await session.scalar(
        select(PaymentTransaction)
        .where(PaymentTransaction.user_id == current_user.id, PaymentTransaction.idempotency_key == payload.idempotency_key)
    )
    if existing is not None:
        original_method = await session.get(PaymentMethod, existing.payment_method_id)
        configuration = original_method.public_configuration if original_method else {}
        return {
            "transaction_id": existing.id,
            "status": existing.status.value,
            "provider_code": existing.provider_code,
            "amount": existing.amount,
            "currency": existing.currency,
            "instructions": (configuration or {}).get("instructions"),
            "checkout_url": (configuration or {}).get("checkout_url"),
        }

    subscription = Subscription(
        user_id=current_user.id,
        plan_id=plan.id,
        status=SubscriptionStatus.PENDING,
    )
    session.add(subscription)
    await session.flush()
    transaction = PaymentTransaction(
        user_id=current_user.id,
        subscription_id=subscription.id,
        payment_method_id=method.id,
        provider_code=method.provider_code,
        idempotency_key=payload.idempotency_key,
        status=PaymentStatus.PENDING,
        amount=plan.price_amount,
        currency=plan.currency,
    )
    session.add(transaction)
    await session.commit()
    configuration = method.public_configuration or {}
    return {
        "transaction_id": transaction.id,
        "status": transaction.status.value,
        "provider_code": transaction.provider_code,
        "amount": transaction.amount,
        "currency": transaction.currency,
        "instructions": configuration.get("instructions"),
        "checkout_url": configuration.get("checkout_url"),
    }
