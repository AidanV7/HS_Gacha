"""
Hashes user password and generates session token
"""

import hashlib
import secrets

from datetime import datetime, timedelta, timezone

from argon2 import PasswordHasher

from argon2.exceptions import (
    InvalidHashError,
    VerificationError,
    VerifyMismatchError
)

from .config import settings


password_hasher = PasswordHasher()


def hash_password(password: str) -> str:

    if len(password) < 12:
        raise ValueError(
            "Password must contain at least 12 characters."
        )

    if len(password) > 1024:
        raise ValueError("Password is too long.")

    return password_hasher.hash(password)


def verify_password(
    encoded_hash: str,
    password: str
) -> bool:

    try:

        return password_hasher.verify(
            encoded_hash,
            password
        )

    except (
        VerifyMismatchError,
        VerificationError,
        InvalidHashError
    ):

        return False


def generate_session_token() -> str:

    return secrets.token_urlsafe(32)


def hash_session_token(token: str) -> bytes:

    return hashlib.sha256(
        token.encode("utf-8")
    ).digest()


def generate_session_expiration() -> datetime:

    return (
        datetime.now(timezone.utc)
        + timedelta(days=settings.session_ttl_days)
    )
