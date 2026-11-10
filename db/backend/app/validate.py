"""
Validates/sanitizes JSON fields
"""

from pydantic import BaseModel, Field


class RegisterRequest(BaseModel):

    username: str = Field(
        min_length=3,
        max_length=32,
        pattern=r"^[A-Za-z0-9_]+$"
    )

    password: str = Field(
        min_length=12,
        max_length=1024
    )


class LoginRequest(BaseModel):

    username: str = Field(
        min_length=1,
        max_length=32
    )

    password: str = Field(
        min_length=1,
        max_length=1024
    )


class ExperienceRequest(BaseModel):

    amount: int = Field(
        gt=0,
        le=1_000_000
    )
