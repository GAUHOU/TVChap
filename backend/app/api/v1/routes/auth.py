from datetime import UTC, datetime, timedelta
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status
from starlette.concurrency import run_in_threadpool
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.dependencies import get_current_user
from app.core.config import settings
from app.core.security import (
    create_access_token,
    create_refresh_token,
    hash_password,
    hash_refresh_token,
    verify_password,
)
from app.db.session import get_session
from app.models.identity import AuthSession, User, UserRole
from app.schemas.auth import LoginRequest, LogoutRequest, RefreshRequest, SignupRequest, TokenResponse, UserRead

router = APIRouter(prefix="/auth", tags=["authentication"])
SessionDep = Annotated[AsyncSession, Depends(get_session)]


async def issue_tokens(session: AsyncSession, user: User) -> TokenResponse:
    refresh_token = create_refresh_token()
    auth_session = AuthSession(
        user_id=user.id,
        refresh_token_hash=hash_refresh_token(refresh_token),
        expires_at=datetime.now(UTC) + timedelta(days=settings.refresh_token_days),
    )
    session.add(auth_session)
    await session.commit()
    await session.refresh(user)
    return TokenResponse(
        access_token=create_access_token(user.id, user.role.value),
        expires_in=settings.access_token_minutes * 60,
        refresh_token=refresh_token,
        user=UserRead.model_validate(user),
    )


@router.post("/signup", response_model=TokenResponse, status_code=status.HTTP_201_CREATED)
async def signup(payload: SignupRequest, session: SessionDep) -> TokenResponse:
    user = User(
        email=str(payload.email).lower(),
        phone_number=payload.phone_number,
        display_name=payload.display_name,
        password_hash=await run_in_threadpool(hash_password, payload.password),
        role=UserRole.USER,
    )
    session.add(user)
    try:
        await session.flush()
        return await issue_tokens(session, user)
    except IntegrityError:
        await session.rollback()
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Email or phone number already registered") from None


@router.post("/login", response_model=TokenResponse)
async def login(payload: LoginRequest, session: SessionDep) -> TokenResponse:
    if payload.email is not None:
        query = select(User).where(User.email == str(payload.email).lower())
    else:
        query = select(User).where(User.phone_number == payload.phone_number)
    result = await session.scalars(query)
    user = result.one_or_none()
    password_matches = (
        await run_in_threadpool(verify_password, payload.password, user.password_hash)
        if user is not None
        else False
    )
    if user is None or not user.is_active or not password_matches:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid email or password",
            headers={"WWW-Authenticate": "Bearer"},
        )
    return await issue_tokens(session, user)


@router.post("/refresh", response_model=TokenResponse)
async def refresh(payload: RefreshRequest, session: SessionDep) -> TokenResponse:
    now = datetime.now(UTC)
    result = await session.scalars(
        select(AuthSession)
        .where(AuthSession.refresh_token_hash == hash_refresh_token(payload.refresh_token))
        .with_for_update()
    )
    old_session = result.one_or_none()
    if old_session is None or old_session.revoked_at is not None or old_session.expires_at <= now:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Refresh token is invalid or expired")
    user = await session.get(User, old_session.user_id)
    if user is None or not user.is_active:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="User is inactive")
    old_session.revoked_at = now
    new_tokens = await issue_tokens(session, user)
    return new_tokens


@router.post("/logout", status_code=status.HTTP_204_NO_CONTENT)
async def logout(payload: LogoutRequest, session: SessionDep) -> None:
    result = await session.scalars(
        select(AuthSession).where(AuthSession.refresh_token_hash == hash_refresh_token(payload.refresh_token))
    )
    auth_session = result.one_or_none()
    if auth_session is not None and auth_session.revoked_at is None:
        auth_session.revoked_at = datetime.now(UTC)
        await session.commit()


@router.get("/me", response_model=UserRead)
async def me(current_user: Annotated[User, Depends(get_current_user)]) -> User:
    return current_user
