import csv
import io
import sqlite3
from concurrent.futures import ThreadPoolExecutor
from uuid import uuid4

import pytest
from fastapi.testclient import TestClient

from vuelto.calendar import today
from vuelto.demo import DEMO_PASSWORD, seed
from vuelto.main import create_app


@pytest.fixture
def service(tmp_path):
    path = tmp_path / "demo.sqlite3"
    with TestClient(create_app(path)) as client:
        yield client, path


def register(client, email):
    response = client.post("/auth/register", json={"name": "Alex", "email": email, "password": DEMO_PASSWORD})
    assert response.status_code == 201
    return headers(response)


def headers(response):
    return {"Authorization": "Bearer " + response.json()["token"]}


def movement(**overrides):
    return {
        "request_id": str(uuid4()), "kind": "expense", "currency": "VES", "amount_minor": 1050,
        "category": "Alimentación", "entry_date": today().isoformat(), "note": "", **overrides,
    }


def test_session_and_empty_account(service):
    client, path = service
    auth = register(client, "NEW@example.com")
    assert client.get("/auth/me", headers=auth).json()["email"] == "new@example.com"
    assert client.get("/movements", headers=auth).json() == []
    assert client.get("/home?currency=VES", headers=auth).json()["summary"]["balance_minor"] == 0
    assert client.post("/auth/logout", headers=auth).status_code == 204
    assert client.get("/auth/me", headers=auth).status_code == 401
    auth = headers(client.post("/auth/login", json={"email": "new@example.com", "password": DEMO_PASSWORD}))
    with sqlite3.connect(path) as db:
        db.execute("UPDATE sessions SET expires = 0")
    assert client.get("/auth/me", headers=auth).status_code == 401


def test_movements_isolation_idempotency_filters_export(service):
    client, _ = service
    auth = register(client, "one@example.com")
    other = register(client, "two@example.com")
    entry = movement(note='Café con leche\n' + 'acción; "' * 500, payment="Pago móvil")
    with ThreadPoolExecutor(max_workers=2) as pool:
        responses = list(pool.map(lambda _: client.post("/movements", headers=auth, json=entry), range(2)))
    assert responses[0].status_code == responses[1].status_code == 201
    created = responses[0].json()
    assert created == responses[1].json()
    assert client.post("/movements", headers=auth, json=movement(currency="USD", amount_minor=999)).status_code == 201
    month = today().isoformat()[:7]
    filters = {"month": month, "currency": "VES", "kind": "expense", "search": "CAFÉ"}
    assert client.get("/movements", headers=auth, params=filters).json() == [created]
    assert client.get("/movements", headers=auth, params={"search": "ALIMENTACIÓN"}).json()
    exported = client.get("/movements/export", headers=auth, params=filters)
    assert list(csv.reader(io.StringIO(exported.content.decode("utf-8-sig")), delimiter=";"))[1][3:6] == [
        "10,50", "Alimentación", entry["note"],
    ]
    assert client.get("/home?currency=USD", headers=auth).json()["summary"]["balance_minor"] == -999
    url = f"/movements/{created['id']}"
    assert client.get("/movements", headers=other).json() == []
    assert client.put(url, headers=other, json=entry).status_code == 404
    assert client.delete(url, headers=other).status_code == 404
    assert client.put(url, headers=auth, json={**entry, "amount_minor": 2075}).json()["amount_minor"] == 2075
    assert client.delete(url, headers=auth).status_code == 204
    assert client.post("/movements", headers=auth, json=entry).json() == created
    assert client.get("/movements", headers=auth, params={"currency": "VES"}).json() == []
    assert client.post("/movements", headers=auth, json=movement(amount_minor=1.5)).status_code == 422


def test_home_recent_includes_both_currencies(service):
    client, _ = service
    auth = register(client, "home@example.com")
    ves = client.post("/movements", headers=auth, json=movement(currency="VES", amount_minor=1000)).json()
    usd = client.post("/movements", headers=auth, json=movement(currency="USD", amount_minor=2000)).json()
    home = client.get("/home", headers=auth, params={"currency": "VES"}).json()
    assert [row["id"] for row in home["recent"]] == [usd["id"], ves["id"]]
    assert home["summary"]["balance_minor"] == -1000


def test_binance_payment_accepted(service):
    client, _ = service
    auth = register(client, "binance@example.com")
    response = client.post("/movements", headers=auth, json=movement(payment="Binance"))
    assert response.status_code == 201
    assert response.json()["payment"] == "Binance"


def test_demo_and_pro_reports(service):
    client, path = service
    seed(path)
    seed(path)
    plans = {}
    for plan in ("gratis", "pro"):
        auth = headers(client.post("/auth/login", json={"email": f"{plan}@vuelto.example", "password": DEMO_PASSWORD}))
        rows = client.get("/movements", headers=auth).json()
        assert len(rows) == 8
        assert {r["currency"] for r in rows} == {"USD", "VES"}
        assert len({r["entry_date"][:7] for r in rows}) == 2
        plans[plan] = auth, client.get("/reports?currency=USD", headers=auth).json()
    auth, free = plans["gratis"]
    _, pro = plans["pro"]
    assert free["current"]["balance_minor"] == 6400
    assert "previous" not in free and "categories" not in free["current"]
    assert pro["current"]["balance_minor"] == 17850
    assert pro["previous"]["income_minor"] == 23650
    assert len(pro["current"]["categories"]) == 2
    assert pro["balance_change_minor"] == 225
    assert client.post("/plan/trial", headers=auth).json()["pro"]
    assert client.get("/auth/me", headers=auth).json()["pro"]
    empty = client.get("/reports?currency=VES&month=2000-01", headers=auth).json()
    assert empty["current"]["categories"] == [] and empty["previous"]["balance_minor"] == 0
    assert client.get("/reports?currency=VES&month=9999-12", headers=auth).status_code == 422
