from datetime import UTC, datetime
from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import func, select, update
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.dependencies import require_admin
from app.core.config import settings
from app.db.session import get_session
from app.models.identity import AuthSession, User, UserRole
from app.models.platform import Notification, Permission, PlatformSetting, RolePermission
from app.models.membership import SubscriptionPlan
from app.schemas.admin import (
    AdminNotificationRead,
    AdminUserRead,
    NotificationBroadcast,
    NotificationBroadcastResult,
    PlaybackSettingsRead,
    PlaybackSettingsUpdate,
    RoleRead,
    UserActiveUpdate,
    UserRoleUpdate,
)
from app.schemas.membership import SubscriptionPlanCreate, SubscriptionPlanRead, SubscriptionPlanUpdate

router = APIRouter(prefix="/admin", tags=["administration"])
SessionDep = Annotated[AsyncSession, Depends(get_session)]
AdminDep = Annotated[User, Depends(require_admin)]


@router.post("/plans", response_model=SubscriptionPlanRead, status_code=status.HTTP_201_CREATED)
async def create_plan(
    payload: SubscriptionPlanCreate,
    current_admin: AdminDep,
    session: SessionDep,
) -> SubscriptionPlan:
    if current_admin.role != UserRole.SUPERADMIN:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Superadmin role required")
    plan = SubscriptionPlan(**payload.model_dump())
    session.add(plan)
    try:
        await session.commit()
    except IntegrityError:
        await session.rollback()
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Plan slug already exists") from None
    await session.refresh(plan)
    return plan


@router.patch("/plans/{plan_id}", response_model=SubscriptionPlanRead)
async def update_plan(
    plan_id: UUID,
    payload: SubscriptionPlanUpdate,
    current_admin: AdminDep,
    session: SessionDep,
) -> SubscriptionPlan:
    if current_admin.role != UserRole.SUPERADMIN:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Superadmin role required")
    plan = await session.get(SubscriptionPlan, plan_id)
    if plan is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Plan not found")
    for field, value in payload.model_dump(exclude_unset=True).items():
        setattr(plan, field, value)
    await session.commit()
    await session.refresh(plan)
    return plan


@router.patch("/users/{user_id}/role", response_model=dict[str, str])
async def update_user_role(
    user_id: UUID,
    payload: UserRoleUpdate,
    current_admin: AdminDep,
    session: SessionDep,
) -> dict[str, str]:
    if current_admin.role != UserRole.SUPERADMIN:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Superadmin role required")
    user = await session.get(User, user_id)
    if user is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User not found")
    if user.id == current_admin.id and payload.role != UserRole.SUPERADMIN:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="You cannot remove your own superadmin role")
    if user.role == UserRole.SUPERADMIN and payload.role != UserRole.SUPERADMIN and user.is_active:
        active_superadmins = await session.scalar(
            select(func.count(User.id)).where(User.role == UserRole.SUPERADMIN, User.is_active.is_(True))
        )
        if (active_superadmins or 0) <= 1:
            raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="At least one active superadmin must remain")
    user.role = payload.role
    await session.commit()
    return {"user_id": str(user.id), "role": user.role.value}


@router.patch("/users/{user_id}/status", response_model=AdminUserRead)
async def update_user_status(
    user_id: UUID,
    payload: UserActiveUpdate,
    current_admin: AdminDep,
    session: SessionDep,
) -> User:
    if current_admin.role != UserRole.SUPERADMIN:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Superadmin role required")
    user = await session.get(User, user_id)
    if user is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User not found")
    if user.id == current_admin.id and not payload.is_active:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="You cannot deactivate your own account")
    if user.role == UserRole.SUPERADMIN and user.is_active and not payload.is_active:
        active_superadmins = await session.scalar(
            select(func.count(User.id)).where(User.role == UserRole.SUPERADMIN, User.is_active.is_(True))
        )
        if (active_superadmins or 0) <= 1:
            raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="At least one active superadmin must remain")
    user.is_active = payload.is_active
    if not payload.is_active:
        await session.execute(
            update(AuthSession)
            .where(AuthSession.user_id == user.id, AuthSession.revoked_at.is_(None))
            .values(revoked_at=datetime.now(UTC))
        )
    await session.commit()
    await session.refresh(user)
    return user


@router.get("/users", response_model=list[AdminUserRead])
async def list_users(
    _: AdminDep,
    session: SessionDep,
) -> list[User]:
    result = await session.scalars(select(User).order_by(User.created_at.desc()).limit(200))
    return list(result.all())


@router.get("/roles", response_model=list[RoleRead])
async def list_roles(_: AdminDep, session: SessionDep) -> list[dict]:
    permissions = await session.scalars(select(Permission).order_by(Permission.key))
    permission_rows = list(permissions.all())
    assignments = await session.execute(
        select(RolePermission.role_name, Permission.key, Permission.description)
        .join(Permission, Permission.id == RolePermission.permission_id)
        .order_by(Permission.key)
    )
    by_role: dict[UserRole, list[dict[str, str]]] = {role: [] for role in UserRole}
    for role, key, description in assignments:
        by_role[role].append({"key": key, "description": description})
    return [{"name": role, "permissions": by_role[role]} for role in UserRole]


@router.get("/settings/playback", response_model=PlaybackSettingsRead)
async def get_playback_settings(_: AdminDep, session: SessionDep) -> dict[str, int]:
    stored = await session.get(PlatformSetting, "playback.trial_duration_seconds")
    duration = stored.value.get("value") if stored is not None else settings.trial_duration_seconds
    return {"trial_duration_seconds": int(duration)}


@router.patch("/settings/playback", response_model=PlaybackSettingsRead)
async def update_playback_settings(
    payload: PlaybackSettingsUpdate,
    current_admin: AdminDep,
    session: SessionDep,
) -> dict[str, int]:
    if current_admin.role != UserRole.SUPERADMIN:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Superadmin role required")
    key = "playback.trial_duration_seconds"
    stored = await session.get(PlatformSetting, key)
    if stored is None:
        stored = PlatformSetting(key=key, value={"value": payload.trial_duration_seconds}, updated_by=current_admin.id)
        session.add(stored)
    else:
        stored.value = {"value": payload.trial_duration_seconds}
        stored.updated_by = current_admin.id
    await session.commit()
    return {"trial_duration_seconds": payload.trial_duration_seconds}


@router.get("/notifications", response_model=list[AdminNotificationRead])
async def list_notifications(_: AdminDep, session: SessionDep) -> list[dict]:
    result = await session.execute(
        select(Notification, User.email)
        .join(User, User.id == Notification.user_id)
        .order_by(Notification.created_at.desc())
        .limit(200)
    )
    return [
        {
            "id": notification.id,
            "recipient_email": email,
            "kind": notification.kind,
            "title": notification.title,
            "body": notification.body,
            "created_at": notification.created_at,
            "sent_at": notification.sent_at,
        }
        for notification, email in result
    ]


@router.post("/notifications", response_model=NotificationBroadcastResult, status_code=status.HTTP_201_CREATED)
async def create_notification_broadcast(
    payload: NotificationBroadcast,
    _: AdminDep,
    session: SessionDep,
) -> NotificationBroadcastResult:
    if payload.recipient_user_id is None:
        recipient_ids = list(
            (await session.scalars(select(User.id).where(User.is_active.is_(True)))).all()
        )
    else:
        recipient = await session.scalar(
            select(User).where(User.id == payload.recipient_user_id, User.is_active.is_(True))
        )
        if recipient is None:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Active recipient not found")
        recipient_ids = [recipient.id]
    if not recipient_ids:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="No active recipients")

    sent_at = datetime.now(UTC)
    session.add_all(
        Notification(
            user_id=user_id,
            kind=payload.kind,
            title=payload.title,
            body=payload.body,
            payload={},
            sent_at=sent_at,
        )
        for user_id in recipient_ids
    )
    await session.commit()
    return NotificationBroadcastResult(recipients_count=len(recipient_ids), sent_at=sent_at)
