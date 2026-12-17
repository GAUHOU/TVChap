from uuid import UUID
from typing import Literal

from pydantic import AnyHttpUrl, BaseModel, ConfigDict, Field, field_validator, model_validator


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


class CategoryPatch(BaseModel):
    name: str | None = Field(default=None, min_length=2, max_length=100)
    slug: str | None = Field(
        default=None,
        min_length=2,
        max_length=120,
        pattern=r"^[a-z0-9]+(?:-[a-z0-9]+)*$",
    )
    description: str | None = None
    icon_url: str | None = Field(default=None, max_length=500)
    sort_order: int | None = Field(default=None, ge=0)
    is_active: bool | None = None


class ChannelCreate(BaseModel):
    country_id: UUID
    name: str = Field(min_length=2, max_length=160)
    slug: str = Field(min_length=2, max_length=180, pattern=r"^[a-z0-9]+(?:-[a-z0-9]+)*$")
    description: str | None = None
    logo_url: str | None = Field(default=None, max_length=500)
    banner_urls: list[str] = Field(min_length=2, max_length=3)
    banner_descriptions: list[str] = Field(default_factory=list, max_length=3)
    stream_url: AnyHttpUrl
    stream_protocol: Literal["hls", "dash"] = "hls"
    category_ids: list[UUID] = Field(default_factory=list)
    is_free: bool = False
    is_active: bool = False

    @field_validator("banner_descriptions")
    @classmethod
    def limit_banner_description_length(cls, value: list[str]) -> list[str]:
        if any(len(description) > 2000 for description in value):
            raise ValueError("La description d’une bannière ne peut pas dépasser 2 000 caractères.")
        return [description.strip() for description in value]

    @model_validator(mode="after")
    def align_banner_descriptions(self):
        if not self.banner_descriptions:
            self.banner_descriptions = [""] * len(self.banner_urls)
        elif len(self.banner_descriptions) != len(self.banner_urls):
            raise ValueError("Chaque bannière doit avoir une description correspondante.")
        return self


class ChannelPatch(BaseModel):
    country_id: UUID | None = None
    name: str | None = Field(default=None, min_length=2, max_length=160)
    slug: str | None = Field(default=None, min_length=2, max_length=180, pattern=r"^[a-z0-9]+(?:-[a-z0-9]+)*$")
    description: str | None = None
    logo_url: str | None = Field(default=None, max_length=500)
    banner_urls: list[str] | None = Field(default=None, min_length=2, max_length=3)
    banner_descriptions: list[str] | None = Field(default=None, max_length=3)
    stream_url: AnyHttpUrl | None = None
    stream_protocol: Literal["hls", "dash"] | None = None
    category_ids: list[UUID] | None = None
    is_free: bool | None = None

    @field_validator("banner_descriptions")
    @classmethod
    def limit_banner_description_length(
        cls, value: list[str] | None
    ) -> list[str] | None:
        if value is not None and any(len(description) > 2000 for description in value):
            raise ValueError("La description d’une bannière ne peut pas dépasser 2 000 caractères.")
        return [description.strip() for description in value] if value is not None else None


class ProgramCreate(BaseModel):
    channel_id: UUID
    title: str = Field(min_length=2, max_length=200)
    description: str = Field(min_length=1, max_length=5000)
    presentation_image_url: str = Field(min_length=1, max_length=500)
    banner_image_url: str = Field(min_length=1, max_length=500)
    schedules: list[str] = Field(min_length=1, max_length=20)
    is_active: bool = True

    @field_validator("schedules")
    @classmethod
    def validate_schedules(cls, value: list[str]) -> list[str]:
        cleaned = [item.strip() for item in value]
        if any(not item for item in cleaned):
            raise ValueError("Chaque horaire doit être renseigné.")
        if any(len(item) > 120 for item in cleaned):
            raise ValueError("Un horaire ne peut pas dépasser 120 caractères.")
        return cleaned


class ProgramPatch(BaseModel):
    channel_id: UUID | None = None
    title: str | None = Field(default=None, min_length=2, max_length=200)
    description: str | None = Field(default=None, min_length=1, max_length=5000)
    presentation_image_url: str | None = Field(default=None, min_length=1, max_length=500)
    banner_image_url: str | None = Field(default=None, min_length=1, max_length=500)
    schedules: list[str] | None = Field(default=None, min_length=1, max_length=20)
    is_active: bool | None = None

    @field_validator("schedules")
    @classmethod
    def validate_schedules(cls, value: list[str] | None) -> list[str] | None:
        if value is None:
            return None
        cleaned = [item.strip() for item in value]
        if any(not item for item in cleaned):
            raise ValueError("Chaque horaire doit être renseigné.")
        if any(len(item) > 120 for item in cleaned):
            raise ValueError("Un horaire ne peut pas dépasser 120 caractères.")
        return cleaned


class ProgramChannelRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    name: str
    slug: str
    logo_url: str | None


class ProgramRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    channel_id: UUID
    title: str
    description: str
    presentation_image_url: str
    banner_image_url: str
    schedules: list[str]
    is_active: bool
    channel: ProgramChannelRead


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
    banner_urls: list[str]
    banner_descriptions: list[str]
    is_free: bool
    is_active: bool
    country: CountryRead
    categories: list[CategoryRead]


class AdminChannelRead(ChannelRead):
    """Channel response for administrators, including its protected playback URL."""

    stream_url: AnyHttpUrl | None = None
    stream_protocol: Literal["hls", "dash"] | None = None
