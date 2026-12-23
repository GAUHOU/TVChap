from datetime import datetime
from uuid import UUID

from pydantic import AnyHttpUrl, BaseModel, ConfigDict, Field

from app.schemas.catalog import ChannelRead


class SubscriptionPlanRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    name: str
    slug: str
    duration_seconds: int
    price_amount: int
    currency: str


class SubscriptionPlanCreate(BaseModel):
    name: str = Field(min_length=2, max_length=100)
    slug: str = Field(min_length=2, max_length=120, pattern=r"^[a-z0-9]+(?:-[a-z0-9]+)*$")
    duration_seconds: int = Field(gt=0)
    price_amount: int = Field(ge=0)
    currency: str = Field(default="XOF", min_length=3, max_length=3)
    is_active: bool = True
    sort_order: int = 0


class SubscriptionPlanUpdate(BaseModel):
    name: str | None = Field(default=None, min_length=2, max_length=100)
    duration_seconds: int | None = Field(default=None, gt=0)
    price_amount: int | None = Field(default=None, ge=0)
    currency: str | None = Field(default=None, min_length=3, max_length=3)
    is_active: bool | None = None
    sort_order: int | None = None


class SubscriptionCheckoutCreate(BaseModel):
    plan_id: UUID
    provider_code: str = Field(min_length=2, max_length=48, pattern=r"^[a-z0-9_]+$")
    idempotency_key: str = Field(min_length=8, max_length=128)


class SubscriptionRead(BaseModel):
    id: UUID
    plan: SubscriptionPlanRead
    status: str
    starts_at: datetime | None
    expires_at: datetime | None


class WatchSessionCreate(BaseModel):
    channel_id: UUID
    guest_id: UUID | None = None


class WatchSessionAction(BaseModel):
    guest_id: UUID | None = None


class WatchSessionRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    channel_id: UUID
    access_type: str
    requested_at: datetime
    started_at: datetime | None
    expires_at: datetime | None
    ended_at: datetime | None


class PlaybackAccessRead(BaseModel):
    session: WatchSessionRead
    trial_duration_seconds: int | None
    message: str
    stream_url: AnyHttpUrl | None = None
    stream_protocol: str | None = None


class WatchHistoryRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    channel: ChannelRead
    started_at: datetime
    ended_at: datetime | None
    duration_seconds: int
    data_bytes: int | None
    quality_code: str | None
