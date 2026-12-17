from datetime import datetime
from uuid import UUID

from app.models.identity import UserRole
from pydantic import BaseModel, ConfigDict, EmailStr, Field


class UserRoleUpdate(BaseModel):
    role: UserRole


class UserActiveUpdate(BaseModel):
    is_active: bool


class AdminUserRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    email: EmailStr
    phone_number: str | None
    display_name: str | None
    role: UserRole
    is_active: bool
    created_at: datetime


class NotificationBroadcast(BaseModel):
    kind: str = Field(default="platform_news", min_length=2, max_length=48)
    title: str = Field(min_length=2, max_length=160)
    body: str = Field(min_length=2, max_length=1000)
    recipient_user_id: UUID | None = None


class NotificationBroadcastResult(BaseModel):
    recipients_count: int
    sent_at: datetime


class AdminNotificationRead(BaseModel):
    id: UUID
    recipient_email: EmailStr
    kind: str
    title: str
    body: str
    created_at: datetime
    sent_at: datetime | None


class RolePermissionRead(BaseModel):
    key: str
    description: str


class RoleRead(BaseModel):
    name: UserRole
    permissions: list[RolePermissionRead]


class PlaybackSettingsRead(BaseModel):
    trial_duration_seconds: int


class PlaybackSettingsUpdate(BaseModel):
    trial_duration_seconds: int = Field(ge=30, le=3600)
