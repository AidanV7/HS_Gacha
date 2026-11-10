from fastapi import APIRouter, Depends

from .auth_dependencies import get_current_user


router = APIRouter(
    prefix="/users",
    tags=["users"]
)


@router.get("/me")
def get_me(
    user=Depends(get_current_user)
):

    return {
        "id": user["id"],
        "username": user["username"],
        "creation_date": user["creation_date"].isoformat(),
        "avatar": user["avatar"],
        "faygo": float(user["faygo"]),
        "grist": float(user["grist"])
    }
