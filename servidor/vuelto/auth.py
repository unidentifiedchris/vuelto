import hashlib
import re
import secrets
import time
from typing import Annotated

from fastapi import APIRouter, Depends, Header, HTTPException, Response
from pydantic import BaseModel, Field, field_validator

from .db import database

router = APIRouter(prefix="/auth")
Database = Annotated[object, Depends(database)]
SESSION_SECONDS = 30 * 24 * 60 * 60


class Login(BaseModel):
    email: str = Field(max_length=254)
    password: str = Field(min_length=8, max_length=128)

    @field_validator("email")
    @classmethod
    def normalize_email(cls, value):
        value = value.strip().lower()
        if not re.fullmatch(r"[^\s@]+@[^\s@]+\.[^\s@]+", value):
            raise ValueError("Correo inválido")
        return value


class Registration(Login):
    name: str = Field(min_length=1, max_length=80)

    @field_validator("name", mode="before")
    @classmethod
    def trim_name(cls, value):
        return value.strip() if isinstance(value, str) else value


def password_hash(password, salt=None):
    salt = salt if salt is not None else secrets.token_bytes(16)
    digest = hashlib.scrypt(password.encode(), salt=salt, n=2**15, r=8, p=1, maxmem=64 * 1024**2)
    return f"{salt.hex()}:{digest.hex()}"


def verify_password(password, stored):
    salt = bytes.fromhex(stored.split(":")[0]) if stored else bytes(16)
    candidate = password_hash(password, salt)
    return stored is not None and secrets.compare_digest(candidate, stored)


def digest_token(token):
    return hashlib.sha256(token.encode()).hexdigest()


def profile(account):
    return {
        "id": account["id"], "name": account["name"], "email": account["email"],
        "pro": account["pro_since"] is not None,
    }


def issue_session(db, account):
    token = secrets.token_urlsafe(32)
    now = int(time.time())
    db.execute("DELETE FROM sessions WHERE expires <= ?", (now,))
    db.execute("INSERT INTO sessions VALUES (?, ?, ?)", (digest_token(token), account["id"], now + SESSION_SECONDS))
    return {"token": token, "account": profile(account)}


def session_digest(authorization: Annotated[str | None, Header()] = None):
    scheme, _, token = (authorization or "").partition(" ")
    if scheme.lower() != "bearer" or not token:
        raise HTTPException(401, "Inicia sesión para continuar.")
    return digest_token(token)


def current_account(db: Database, digest: Annotated[str, Depends(session_digest)]):
    account = db.execute(
        "SELECT a.* FROM accounts a JOIN sessions s ON s.account_id = a.id WHERE s.digest = ? AND s.expires > ?",
        (digest, int(time.time())),
    ).fetchone()
    if account is None:
        raise HTTPException(401, "Tu sesión venció. Inicia sesión de nuevo.")
    return account


Account = Annotated[object, Depends(current_account)]


@router.post("/register", status_code=201)
def register(data: Registration, db: Database):
    hashed = password_hash(data.password)
    with db:
        account = db.execute(
            "INSERT INTO accounts (name, email, password) VALUES (?, ?, ?) ON CONFLICT(email) DO NOTHING RETURNING *",
            (data.name, data.email, hashed),
        ).fetchone()
        if account is None:
            raise HTTPException(409, "Ya existe una cuenta con ese correo.")
        return issue_session(db, account)


@router.post("/login")
def login(data: Login, db: Database):
    account = db.execute("SELECT * FROM accounts WHERE email = ?", (data.email,)).fetchone()
    if not verify_password(data.password, account["password"] if account else None):
        raise HTTPException(401, "Revisa el correo y la contraseña.")
    with db:
        return issue_session(db, account)


@router.get("/me")
def me(account: Account):
    return profile(account)


@router.post("/logout", status_code=204)
def logout(db: Database, digest: Annotated[str, Depends(session_digest)]):
    with db:
        db.execute("DELETE FROM sessions WHERE digest = ?", (digest,))
    return Response(status_code=204)
