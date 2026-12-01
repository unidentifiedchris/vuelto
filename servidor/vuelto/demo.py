import argparse
import time
from contextlib import closing
from datetime import timedelta
from uuid import NAMESPACE_URL, uuid5

from .auth import password_hash
from .calendar import today
from .db import connect, database_path, migrate

DEMO_PASSWORD = "VueltoDemo2026!"
DEMO_ACCOUNTS = (
    ("Andrea Gratis", "gratis@vuelto.example", False, (
        ("income", "VES", 520000, "Sueldo", "Primera quincena", "Transferencia"),
        ("expense", "VES", 83550, "Alimentación", "Mercado de la semana", "Pago móvil"),
        ("income", "USD", 8500, "Trabajo independiente", "Diseño para una panadería", "Efectivo"),
        ("expense", "USD", 2100, "Transporte", "Traslados", "Efectivo"),
    )),
    ("Daniel Pro", "pro@vuelto.example", True, (
        ("income", "VES", 970000, "Sueldo", "Pago del mes", "Transferencia"),
        ("expense", "VES", 157025, "Hogar", "Servicios del apartamento", "Pago móvil"),
        ("income", "USD", 24000, "Trabajo independiente", "Proyecto de fotografía", "Transferencia"),
        ("expense", "USD", 6150, "Salud", "Consulta y medicinas", "Efectivo"),
    )),
)


def seed(path):
    migrate(path)
    now = today()
    previous = now.replace(day=1) - timedelta(days=1)
    with closing(connect(path)) as db, db:
        for name, email, pro, entries in DEMO_ACCOUNTS:
            account = db.execute(
                "INSERT INTO accounts (name, email, password, pro_since) VALUES (?, ?, ?, ?) "
                "ON CONFLICT(email) DO NOTHING RETURNING id",
                (name, email, password_hash(DEMO_PASSWORD), int(time.time()) if pro else None),
            ).fetchone()
            if account is None:
                continue
            for period, day in enumerate((now, previous)):
                for index, (kind, currency, amount, category, note, payment) in enumerate(entries):
                    request_id = str(uuid5(NAMESPACE_URL, f"{email}/{period}/{index}"))
                    db.execute(
                        "INSERT INTO movements (account_id, request_id, kind, currency, amount_minor, category, entry_date, note, payment) "
                        "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
                        (account["id"], request_id, kind, currency, amount - period * (350 if kind == "income" else 125),
                         category, day.isoformat(), note, payment),
                    )


def main():
    parser = argparse.ArgumentParser(description="Carga cuentas y movimientos ficticios.")
    parser.add_argument("--db", default=database_path(), help="Archivo SQLite de prueba")
    args = parser.parse_args()
    seed(args.db)
    for _, email, _, _ in DEMO_ACCOUNTS:
        print(email)
    print(f"Contraseña de prueba para ambas cuentas: {DEMO_PASSWORD}")


if __name__ == "__main__":
    main()
