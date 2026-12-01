from datetime import date, datetime
from zoneinfo import ZoneInfo

from fastapi import HTTPException

CARACAS = ZoneInfo("America/Caracas")


def today():
    return datetime.now(CARACAS).date()


def resolve_month(month):
    if month is None:
        return today().replace(day=1)
    try:
        return date.fromisoformat(f"{month}-01")
    except ValueError as error:
        raise HTTPException(422, "Elige un mes válido.") from error


def next_month(month):
    if month.month == 12:
        return month.replace(year=month.year + 1, month=1)
    return month.replace(month=month.month + 1)


def month_key(day):
    return day.isoformat()[:7]
