"""
Contains functions used for user authorization
"""

from typing import Annotated

from fastapi import Depends, HTTPException

from fastapi.security import (
    HTTPAuthorizationCredentials,
    HTTPBearer
)

from psycopg.rows import dict_row

from .database import get_connection
from .security import hash_session_token


bearer_scheme = HTTPBearer(auto_error=False)


def get_current_user(
    credentials: Annotated[
        HTTPAuthorizationCredentials | None,
        Depends(bearer_scheme)
    ],
    connection=Depends(get_connection)
) -> dict:

    if (
        credentials is None
        or credentials.scheme.lower() != "bearer"
    ):

        raise HTTPException(
            status_code=401,
            detail="Authentication required.",
            headers={"WWW-Authenticate": "Bearer"}
        )

    token_hash = hash_session_token(
        credentials.credentials
    )

    with connection.cursor(row_factory=dict_row) as cursor:

        cursor.execute(
            """
            SELECT
                u.id,
                u.username,
                u.creation_date,
                u.avatar,
                u.faygo,
                u.grist,
                s.id AS session_id

            FROM sessions AS s

            JOIN users AS u
                ON u.id = s.user_id

            WHERE s.token_hash = %s
                AND s.revoked_at IS NULL
                AND s.expires_at > NOW()
            """,
            (token_hash,)
        )

        user = cursor.fetchone()

    if user is None:

        raise HTTPException(
            status_code=401,
            detail="Session is invalid or expired.",
            headers={"WWW-Authenticate": "Bearer"}
        )

    return user
