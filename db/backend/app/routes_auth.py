"""
Contains registration, login, and logout routes
"""

from fastapi import APIRouter, Depends, HTTPException, status

from psycopg import IntegrityError
from psycopg.rows import dict_row

from .database import get_connection
from .auth_dependencies import get_current_user

from .validate import (
    RegisterRequest,
    LoginRequest
)

from .security import (
    hash_password,
    verify_password,
    generate_session_token,
    hash_session_token,
    generate_session_expiration
)


router = APIRouter(
    prefix="/auth",
    tags=["authentication"]
)


def public_user(row: dict) -> dict:

    return {
        "id": row["id"],
        "username": row["username"],
        "creation_date": row["creation_date"].isoformat(),
        "avatar": row["avatar"],
        "faygo": float(row["faygo"]),
        "grist": float(row["grist"])
    }


@router.post(
    "/register",
    status_code=status.HTTP_201_CREATED
)
def register(
    payload: RegisterRequest,
    connection=Depends(get_connection)
):

    try:

        encoded_password = hash_password(
            payload.password
        )

    except ValueError as exc:

        raise HTTPException(
            status_code=400,
            detail=str(exc)
        )

    try:

        with connection.transaction():

            with connection.cursor(row_factory=dict_row) as cursor:

                cursor.execute(
                    """
                    INSERT INTO users (
                        username,
                        passwd
                    )

                    VALUES (%s, %s)

                    RETURNING
                        id,
                        username,
                        creation_date,
                        avatar,
                        faygo,
                        grist
                    """,
                    (
                        payload.username,
                        encoded_password
                    )
                )

                user = cursor.fetchone()

    except IntegrityError:

        raise HTTPException(
            status_code=409,
            detail="Username is already in use."
        )

    return public_user(user)


@router.post("/login")
def login(
    payload: LoginRequest,
    connection=Depends(get_connection)
):

    token = generate_session_token()

    token_hash = hash_session_token(token)

    expires_at = generate_session_expiration()

    with connection.transaction():

        with connection.cursor(row_factory=dict_row) as cursor:

            cursor.execute(
                """
                SELECT
                    id,
                    username,
                    passwd,
                    creation_date,
                    avatar,
                    faygo,
                    grist

                FROM users

                WHERE LOWER(username) = LOWER(%s)
                """,
                (payload.username,)
            )

            user = cursor.fetchone()

            if (
                user is None
                or not verify_password(
                    user["passwd"],
                    payload.password
                )
            ):

                raise HTTPException(
                    status_code=401,
                    detail="Invalid username or password."
                )

            cursor.execute(
                """
                INSERT INTO sessions (
                    user_id,
                    token_hash,
                    expires_at,
                    last_seen_at
                )

                VALUES (%s, %s, %s, NOW())
                """,
                (
                    user["id"],
                    token_hash,
                    expires_at
                )
            )

    return {
        "access_token": token,
        "token_type": "bearer",
        "expires_at": expires_at.isoformat(),
        "user": public_user(user)
    }


@router.post(
    "/logout",
    status_code=status.HTTP_204_NO_CONTENT
)
def logout(
    user=Depends(get_current_user),
    connection=Depends(get_connection)
):

    with connection.transaction():

        with connection.cursor() as cursor:

            cursor.execute(
                """
                UPDATE sessions

                SET revoked_at = NOW()

                WHERE id = %s
                    AND revoked_at IS NULL
                """,
                (user["session_id"],)
            )

    return None
