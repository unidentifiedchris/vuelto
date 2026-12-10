from datetime import timedelta

from fastapi import APIRouter

from .auth import Account, Database
from .calendar import month_key, next_month, resolve_month, today
from .movements import Currency, FIELDS

router = APIRouter()


def period(db, account_id, currency, start, categories=False):
    rows = db.execute(
        """SELECT kind, category, SUM(amount_minor) AS amount_minor FROM movements
           WHERE account_id = ? AND currency = ? AND entry_date >= ? AND entry_date < ?
           GROUP BY kind, category ORDER BY amount_minor DESC, category""",
        (account_id, currency, start.isoformat(), next_month(start).isoformat()),
    ).fetchall()
    income = sum(row["amount_minor"] for row in rows if row["kind"] == "income")
    expense = sum(row["amount_minor"] for row in rows if row["kind"] == "expense")
    return {
        "month": month_key(start), "income_minor": income, "expense_minor": expense, "balance_minor": income - expense,
        **({"categories": [dict(row) for row in rows]} if categories else {}),
    }


@router.get("/home")
def home(db: Database, account: Account, currency: Currency):
    date = today()
    db.execute("BEGIN")
    recent = db.execute(
        f"SELECT {FIELDS} FROM movements WHERE account_id = ? ORDER BY entry_date DESC, id DESC LIMIT 10",
        (account["id"],),
    )
    return {
        "today": date.isoformat(), "summary": period(db, account["id"], currency, date.replace(day=1)),
        "recent": [dict(row) for row in recent],
        "has_movements": db.execute("SELECT 1 FROM movements WHERE account_id = ? LIMIT 1", (account["id"],)).fetchone() is not None,
    }


@router.get("/reports")
def report(db: Database, account: Account, currency: Currency, month: str | None = None, pro: bool = False):
    start = resolve_month(month)
    is_pro = account["pro_since"] is not None or pro
    db.execute("BEGIN")
    result = {"current": period(db, account["id"], currency, start, categories=is_pro),
              "pro": account["pro_since"] is not None}
    if is_pro:
        previous = (start - timedelta(days=1)).replace(day=1)
        result["previous"] = period(db, account["id"], currency, previous)
        result["balance_change_minor"] = result["current"]["balance_minor"] - result["previous"]["balance_minor"]
    return result
