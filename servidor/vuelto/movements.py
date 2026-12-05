import csv
import io
import json
from datetime import date
from typing import Literal
from uuid import UUID

from fastapi import APIRouter, HTTPException, Query, Response
from pydantic import BaseModel, Field, field_validator

from .auth import Account, Database
from .calendar import next_month, resolve_month

router = APIRouter(prefix="/movements")
Kind = Literal["expense", "income"]
Currency = Literal["VES", "USD"]
Payment = Literal["Pago móvil", "Transferencia", "Efectivo", "Binance"]
CATEGORIES = {
    "expense": ["Alimentación", "Transporte", "Hogar", "Salud", "Compras", "Entretenimiento", "Otros gastos"],
    "income": ["Sueldo", "Trabajo independiente", "Regalos", "Otros ingresos"],
}
FIELDS = "id, kind, currency, amount_minor, category, entry_date, note, payment"
WRITE_FIELDS = "kind, currency, amount_minor, category, entry_date, note, payment"


class Movement(BaseModel):
    kind: Kind
    currency: Currency
    amount_minor: int = Field(strict=True, ge=1, le=99_999_999_999)
    category: str
    entry_date: date
    note: str = Field(default="", max_length=8000)
    payment: Payment | None = None

    @field_validator("category")
    @classmethod
    def valid_category(cls, value, info):
        if value not in CATEGORIES.get(info.data.get("kind"), []):
            raise ValueError("Elige una categoría para este tipo de movimiento.")
        return value

    @field_validator("entry_date")
    @classmethod
    def valid_date(cls, value):
        if not 1900 <= value.year <= 9998:
            raise ValueError("Elige una fecha válida.")
        return value

    def values(self):
        return (self.kind, self.currency, self.amount_minor, self.category, self.entry_date.isoformat(), self.note, self.payment)


class NewMovement(Movement):
    request_id: UUID


def find_movements(db, account_id, month=None, currency=None, kind=None, search=None):
    clauses = ["account_id = ?"]
    values = [account_id]
    if month is not None:
        start = resolve_month(month)
        clauses.append("entry_date >= ? AND entry_date < ?")
        values.extend((start.isoformat(), next_month(start).isoformat()))
    if currency:
        clauses.append("currency = ?")
        values.append(currency)
    if kind:
        clauses.append("kind = ?")
        values.append(kind)
    where = " AND ".join(clauses)
    rows = db.execute(f"SELECT {FIELDS} FROM movements WHERE {where} ORDER BY entry_date DESC, id DESC", values)
    needle = (search or "").strip().casefold()
    return [dict(row) for row in rows if needle in row["category"].casefold() or needle in row["note"].casefold()]


@router.get("/categories")
def categories(account: Account):
    return CATEGORIES


@router.get("")
def list_movements(db: Database, account: Account, month: str | None = None, currency: Currency | None = None,
                   kind: Kind | None = None, search: str | None = Query(default=None, max_length=8000)):
    return find_movements(db, account["id"], month, currency, kind, search)


def csv_cell(value):
    if value.lstrip().startswith(("=", "+", "-", "@")) or value.startswith(("\t", "\r", "\n")):
        return "'" + value
    return value


@router.get("/export")
def export(db: Database, account: Account, month: str | None = None, currency: Currency | None = None,
           kind: Kind | None = None, search: str | None = Query(default=None, max_length=8000)):
    output = io.StringIO(newline="")
    writer = csv.writer(output, delimiter=";")
    writer.writerow(["Fecha", "Tipo", "Moneda", "Monto", "Categoría", "Nota", "Medio de pago"])
    for row in find_movements(db, account["id"], month, currency, kind, search):
        whole, cents = divmod(row["amount_minor"], 100)
        writer.writerow([
            row["entry_date"], "Ingreso" if row["kind"] == "income" else "Gasto", row["currency"],
            f"{whole},{cents:02}", row["category"], csv_cell(row["note"]), row["payment"] or "",
        ])
    return Response(
        output.getvalue().encode("utf-8-sig"), media_type="text/csv; charset=utf-8",
        headers={"Content-Disposition": 'attachment; filename="vuelto.csv"'},
    )


@router.post("", status_code=201)
def create(data: NewMovement, db: Database, account: Account):
    request_id = str(data.request_id)
    with db:
        db.execute("BEGIN IMMEDIATE")
        previous = db.execute(
            "SELECT result FROM movement_requests WHERE account_id = ? AND request_id = ?", (account["id"], request_id)
        ).fetchone()
        if previous:
            return json.loads(previous["result"])
        row = db.execute(
            f"INSERT INTO movements (account_id, request_id, {WRITE_FIELDS}) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?) RETURNING {FIELDS}",
            (account["id"], request_id, *data.values()),
        ).fetchone()
        result = dict(row)
        db.execute("INSERT INTO movement_requests VALUES (?, ?, ?)", (account["id"], request_id, json.dumps(result)))
        return result


@router.put("/{movement_id}")
def update(movement_id: int, data: Movement, db: Database, account: Account):
    with db:
        row = db.execute(
            f"UPDATE movements SET ({WRITE_FIELDS}) = (?, ?, ?, ?, ?, ?, ?) WHERE id = ? AND account_id = ? RETURNING {FIELDS}",
            (*data.values(), movement_id, account["id"]),
        ).fetchone()
        if row is None:
            raise HTTPException(404, "No encontramos ese movimiento.")
        return dict(row)


@router.delete("/{movement_id}", status_code=204)
def delete(movement_id: int, db: Database, account: Account):
    with db:
        if not db.execute("DELETE FROM movements WHERE id = ? AND account_id = ?", (movement_id, account["id"])).rowcount:
            raise HTTPException(404, "No encontramos ese movimiento.")
    return Response(status_code=204)
