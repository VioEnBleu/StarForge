---
name: fastapi-backend
description: Build Python backends with FastAPI - routers, Pydantic models, dependencies, async DB, auth, background tasks, testing, deployment. Use for any FastAPI or Starlette API.
license: MIT
---
# FastAPI

## Structure
```
app/
  main.py          # create app, include routers, middleware, lifespan
  core/config.py   # pydantic-settings Settings (env vars)
  db.py            # engine/session (SQLAlchemy 2.x async or SQLModel)
  models/          # ORM models
  schemas/         # Pydantic request/response models
  routers/         # one file per resource
  services/        # business logic (no FastAPI imports)
  tests/
```

## Rules
- Separate schemas for input/output (`UserCreate`, `UserOut`) - never return ORM objects with password hashes; use `response_model`.
- Dependencies (`Depends`) for DB session, current user, permissions. `Annotated[Session, Depends(get_db)]` style.
- `async def` endpoints only if everything inside is async (async DB driver, httpx.AsyncClient). Blocking libs -> plain `def` (runs in threadpool) or `run_in_threadpool`.
- Startup/shutdown with the `lifespan` context manager (not deprecated `on_event`).
- Errors: `raise HTTPException(status_code=404, detail="...")`; custom exception handlers for domain errors.
- Config via `pydantic-settings`, never hardcoded secrets.
- CORS middleware with explicit origins.
- Long work -> a real queue (see background-jobs); `BackgroundTasks` only for tiny fire-and-forget.

## Testing
`TestClient`/`httpx.AsyncClient(transport=ASGITransport(app))`, override dependencies (`app.dependency_overrides`) for DB/auth, test DB per session.

## Run
Dev: `fastapi dev app/main.py` (or `uvicorn app.main:app --reload`). Prod: `uvicorn --workers N` or gunicorn with uvicorn workers, behind Caddy/Nginx.
