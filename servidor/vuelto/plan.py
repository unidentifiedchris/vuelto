import time

from fastapi import APIRouter

from .auth import Account, Database, profile

router = APIRouter(prefix="/plan")


@router.post("/trial")
def activate_trial(db: Database, account: Account):
    with db:
        row = db.execute(
            "UPDATE accounts SET pro_since = COALESCE(pro_since, ?) WHERE id = ? RETURNING *",
            (int(time.time()), account["id"]),
        ).fetchone()
        return profile(row)
