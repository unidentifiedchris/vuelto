from contextlib import asynccontextmanager

from fastapi import FastAPI

from . import auth, movements, plan, reports
from .db import database_path, migrate


def create_app(path=None):
    @asynccontextmanager
    async def lifespan(app):
        migrate(app.state.database)
        yield

    app = FastAPI(title="Vuelto Va", lifespan=lifespan)
    app.state.database = str(path) if path is not None else database_path()
    for module in (auth, movements, reports, plan):
        app.include_router(module.router)

    @app.get("/health")
    def health():
        return {"status": "ok"}

    return app


app = create_app()
