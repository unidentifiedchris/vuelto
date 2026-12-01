import os
import sqlite3
from contextlib import closing
from pathlib import Path

from fastapi import Request


def connect(path):
    db = sqlite3.connect(path, timeout=10, check_same_thread=False)
    db.row_factory = sqlite3.Row
    db.execute("PRAGMA foreign_keys = ON")
    return db


def database_path():
    return os.getenv("VUELTO_DB", "vuelto.sqlite3")


def migrate(path):
    with closing(connect(path)) as db:
        for script in sorted(Path(__file__).with_name("migrations").glob("*.sql")):
            version = int(script.name.split("_")[0])
            db.execute("BEGIN IMMEDIATE")
            try:
                current = db.execute("PRAGMA user_version").fetchone()[0]
                if current < version:
                    for statement in script.read_text().split(";"):
                        if statement.strip():
                            db.execute(statement)
                    db.execute(f"PRAGMA user_version = {version}")
                db.commit()
            except Exception:
                db.rollback()
                raise


def database(request: Request):
    with closing(connect(request.app.state.database)) as db:
        yield db
