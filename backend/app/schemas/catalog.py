from uuid import UUID
from typing import Literal

from pydantic import AnyHttpUrl, BaseModel, ConfigDict, Field, field_validator


class CountryCreate(BaseModel):
    name: str = Field(min_length=2, max_length=120)
    slug: str = Field(min_length=2, max_length=140, pattern=r"^[a-z0-9]+(?:-[a-z0-9]+)*$")
    code: str = Field(min_length=2, max_length=2)
    flag_url: str | None = Field(default=None, max_length=500)
    is_active: bool = False

    @field_validator("code")
    @classmethod
    def normalize_code(cls, value: str) -> str:
        return value.upper()


class CategoryCreate(BaseModel):
    name: str = Field(min_length=2, max_length=100)
    slug: str = Field(min_length=2, max_length=120, pattern=r"^[a-z0-9]+(?:-[a-z0-9]+)*$")
    description: str | None = None
    icon_url: str | None = Field(default=None, max_length=500)
    sort_order: int = 0
    is_active: bool = True


class ChannelCreate(BaseModel):
    country_id: UUID
    name: str = Field(min_length=2, max_length=160)
    slug: str = Field(min_length=2, max_length=180, pattern=r"^[a-z0-9]+(?:-[a-z0-9]+)*$")
    description: str | None = None
    logo_url: str | None = Field(default=None, max_length=500)
    stream_url: AnyHttpUrl
    stream_protocol: Literal["hls", "dash"] = "hls"
    category_ids: list[UUID] = Field(default_factory=list)
    is_free: bool = False
    is_active: bool = False


class ChannelPatch(BaseModel):
    country_id: UUID | None = None
    name: str | None = Field(default=None, min_length=2, max_length=160)
    slug: str | None = Field(default=None, min_length=2, max_length=180, pattern=r"^[a-z0-9]+(?:-[a-z0-9]+)*$")
    description: str | None = None
    logo_url: str | None = Field(default=None, max_length=500)
    stream_url: AnyHttpUrl | None = None
    stream_protocol: Literal["hls", "dash"] | None = None
    category_ids: list[UUID] | None = None
    is_free: bool | None = None


class CountryRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    name: str
    slug: str
    code: str
    flag_url: str | None
    currency: str
    timezone: str
    languages: list[str]
    sort_order: int
    is_active: bool


class AdminCountryRead(CountryRead):
    active_free_channels: int = 0


class CategoryRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    name: str
    slug: str
    description: str | None
    icon_url: str | None
    sort_order: int
    is_active: bool


class ChannelRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    name: str
    slug: str
    description: str | None
    logo_url: str | None
    is_free: bool
    is_active: bool
    country: CountryRead
    categories: list[CategoryRead]


class AdminChannelRead(ChannelRead):
    """Channel response for administrators, including its protected playback URL."""

    stream_url: AnyHttpUrl | None = None
    stream_protocol: Literal["hls", "dash"] | None = None
