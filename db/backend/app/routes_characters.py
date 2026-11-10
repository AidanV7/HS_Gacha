from fastapi import APIRouter, Depends, HTTPException

from psycopg.rows import dict_row

from .config import settings
from .database import get_connection
from .auth_dependencies import get_current_user
from .validate import ExperienceRequest


router = APIRouter(
    prefix="/characters",
    tags=["characters"]
)


SELECT_CHARACTER = """
    SELECT
        pc.id AS instance_id,
        pc.user_id,
        pc.char_id,

        pc.level,
        pc.experience,

        pc.hp,
        pc.atk,
        pc.speed,
        pc.crit_chance,

        pc.obtained_at,

        c.name,
        c.atk_type,
        c.weaponkind,
        c.skill1,
        c.skill2,
        c.aspect,
        c."class" AS character_class

    FROM player_chars AS pc

    JOIN chars AS c
        ON c.id = pc.char_id
"""


def serialize_character(row: dict) -> dict:

    return {
        "instance_id": row["instance_id"],
        "owner_user_id": row["user_id"],
        "template_id": row["char_id"],

        "name": row["name"],

        "level": row["level"],
        "experience": row["experience"],

        "hp": float(row["hp"]),
        "atk": float(row["atk"]),
        "speed": float(row["speed"]),

        "atk_type": row["atk_type"],
        "weaponkind": row["weaponkind"],

        "skill1": row["skill1"],
        "skill2": row["skill2"],

        "crit_chance": float(row["crit_chance"]),

        "aspect": row["aspect"],
        "character_class": row["character_class"],

        "obtained_at": row["obtained_at"].isoformat()
    }


# GET ALL OWNED CHARACTERS

@router.get("")
def list_characters(
    user=Depends(get_current_user),
    connection=Depends(get_connection)
):

    with connection.cursor(row_factory=dict_row) as cursor:

        cursor.execute(
            SELECT_CHARACTER + """
                WHERE pc.user_id = %s

                ORDER BY
                    pc.obtained_at DESC,
                    pc.id DESC
            """,
            (user["id"],)
        )

        rows = cursor.fetchall()

    return [
        serialize_character(row)
        for row in rows
    ]


# GET ONE CHARACTER

@router.get("/{instance_id}")
def get_character(
    instance_id: int,
    user=Depends(get_current_user),
    connection=Depends(get_connection)
):

    with connection.cursor(row_factory=dict_row) as cursor:

        cursor.execute(
            SELECT_CHARACTER + """
                WHERE pc.id = %s
                    AND pc.user_id = %s
            """,
            (
                instance_id,
                user["id"]
            )
        )

        row = cursor.fetchone()

    if row is None:

        raise HTTPException(
            status_code=404,
            detail="Character not found."
        )

    return serialize_character(row)


# ADD EXPERIENCE AND APPLY LEVEL-UPS

@router.post("/{instance_id}/experience")
def add_experience(
    instance_id: int,
    payload: ExperienceRequest,
    user=Depends(get_current_user),
    connection=Depends(get_connection)
):

    with connection.transaction():

        with connection.cursor(row_factory=dict_row) as cursor:

            cursor.execute(
                """
                SELECT
                    pc.id,
                    pc.level,
                    pc.experience,
                    pc.hp,
                    pc.atk,
                    pc.speed,

                    c.hp AS base_hp,
                    c.atk AS base_atk,
                    c.speed AS base_speed

                FROM player_chars AS pc

                JOIN chars AS c
                    ON c.id = pc.char_id

                WHERE pc.id = %s
                    AND pc.user_id = %s

                FOR UPDATE OF pc
                """,
                (
                    instance_id,
                    user["id"]
                )
            )

            character = cursor.fetchone()

            if character is None:

                raise HTTPException(
                    status_code=404,
                    detail="Character not found."
                )

            level = character["level"]

            experience = (
                character["experience"]
                + payload.amount
            )

            hp = float(character["hp"])
            atk = float(character["atk"])

            levels_gained = 0

            while experience >= (
                level * settings.xp_per_level
            ):

                experience -= (
                    level * settings.xp_per_level
                )

                level += 1
                levels_gained += 1

                hp += (
                    float(character["base_hp"])
                    * settings.hp_gain_per_level
                )

                atk += (
                    float(character["base_atk"])
                    * settings.atk_gain_per_level
                )

            cursor.execute(
                """
                UPDATE player_chars

                SET
                    level = %s,
                    experience = %s,
                    hp = %s,
                    atk = %s,
                    speed = %s

                WHERE id = %s
                """,
                (
                    level,
                    experience,
                    hp,
                    atk,
                    instance_id
                )
            )

    return {
        "instance_id": instance_id,

        "level": level,
        "experience": experience,

        "levels_gained": levels_gained,

        "hp": hp,
        "atk": atk,
    }
