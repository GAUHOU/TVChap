from datetime import datetime
from uuid import UUID

from pydantic import BaseModel, ConfigDict, EmailStr, Field, model_validator


class SignupRequest(BaseModel):
    email: EmailStr
    password: str = Field(min_length=12, max_length=128)
    display_name: str | None = Field(default=None, min_length=1, max_length=120)
    phone_number: str | None = Field(default=None, min_length=8, max_length=32)


class LoginRequest(BaseModel):
    email: EmailStr | None = None
    phone_number: str | None = Field(default=None, min_length=8, max_length=32)
    password: str = Field(min_length=1, max_length=128)

    @model_validator(mode="after")
    def validate_identifier(self) -> "LoginRequest":
        if (self.email is None) == (self.phone_number is None):
            raise ValueError("Provide either an email address or a phone number")
        return self


class RefreshRequest(BaseModel):
    refresh_token: str = Field(min_length=32, max_length=200)


class LogoutRequest(RefreshRequest):
    pass


class UserRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    email: EmailStr
    phone_number: str | None
    display_name: str | None
    avatar_url: str | None
    preferred_country_id: UUID | None
    preferred_language: str
    role: str
    created_at: datetime


class UserProfileUpdate(BaseModel):
    email: EmailStr | None = None
    display_name: str | None = Field(default=None, min_length=1, max_length=120)
    phone_number: str | None = Field(default=None, min_length=8, max_length=32)
    avatar_url: str | None = Field(default=None, max_length=500)
    preferred_country_id: UUID | None = None
    preferred_language: str = Field(default="fr", min_length=2, max_length=8, pattern=r"^[a-z]{2}(-[A-Z]{2})?$")


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    expires_in: int
    refresh_token: str
    user: UserRead
