from datetime import UTC, datetime, timedelta
from base64 import urlsafe_b64encode
from hashlib import sha256
import secrets
from uuid import UUID

import jwt
from cryptography.fernet import Fernet
from argon2 import PasswordHasher
from argon2.exceptions import InvalidHashError, VerifyMismatchError

from app.core.config import settings

password_hasher = PasswordHasher()
JWT_ISSUER = "tvchap-api"
JWT_AUDIENCE = "tvchap-clients"


def hash_password(password: str) -> str:
    return password_hasher.hash(password)


def verify_password(password: str, encoded_hash: str) -> bool:
    try:
        return password_hasher.verify(encoded_hash, password)
    except (VerifyMismatchError, InvalidHashError):
        return False


def create_access_token(user_id: UUID, role: str) -> str:
    now = datetime.now(UTC)
    claims = {
        "sub": str(user_id),
        "role": role,
        "iss": JWT_ISSUER,
        "aud": JWT_AUDIENCE,
        "iat": now,
        "exp": now + timedelta(minutes=settings.access_token_minutes),
        "type": "access",
    }
    return jwt.encode(claims, settings.jwt_secret_key, algorithm="HS256")


def decode_access_token(token: str) -> dict:
    claims = jwt.decode(
        token,
        settings.jwt_secret_key,
        algorithms=["HS256"],
        audience=JWT_AUDIENCE,
        issuer=JWT_ISSUER,
        options={"require": ["sub", "iat", "exp", "iss", "aud", "type"]},
    )
    if claims.get("type") != "access":
        raise jwt.InvalidTokenError("Wrong token type")
    return claims


def create_refresh_token() -> str:
    return secrets.token_urlsafe(48)


def hash_refresh_token(token: str) -> str:
    return sha256(token.encode("utf-8")).hexdigest()


def _stream_url_cipher() -> Fernet:
    key_material = sha256(f"tvchap-video-source:{settings.jwt_secret_key}".encode("utf-8")).digest()
    return Fernet(urlsafe_b64encode(key_material))


def encrypt_stream_url(url: str) -> bytes:
    return _stream_url_cipher().encrypt(url.encode("utf-8"))


def decrypt_stream_url(ciphertext: bytes) -> str:
    return _stream_url_cipher().decrypt(ciphertext).decode("utf-8")
