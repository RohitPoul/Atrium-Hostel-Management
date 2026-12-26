"""Local gateway: auth + REST proxy (PostgREST) + file storage.

  POST /auth/v1/login        username/password -> signed session token
  GET  /auth/v1/me           validate a session token
  ANY  /rest/v1/*            proxied to PostgREST (PostgREST enforces DB permissions from the token)
  ...  /storage/v1/*         photo storage; reading public files is open, everything else needs a token
"""
import mimetypes
import os
import time
import uuid
from collections import defaultdict, deque
from pathlib import Path

import httpx
import uvicorn
from fastapi import Depends, FastAPI, HTTPException, Request, Response
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse, JSONResponse
from pydantic import BaseModel, Field

from auth_common import (
    bearer_token,
    decode_token,
    issue_service_token,
    issue_user_token,
)

BASE_DIR = Path(__file__).resolve().parent.parent
STORAGE_ROOT = BASE_DIR / ".local-supabase" / "storage"
POSTGREST_URL = os.environ.get("POSTGREST_URL", "http://127.0.0.1:54320")
GATEWAY_PORT = int(os.environ.get("SUPABASE_GATEWAY_PORT", "54321"))
MAX_UPLOAD_BYTES = 10 * 1024 * 1024  # 10 MB per file

for default_bucket in ("students", "attendance-images"):
    (STORAGE_ROOT / default_bucket).mkdir(parents=True, exist_ok=True)

http_client = httpx.AsyncClient(timeout=60.0)


async def lifespan(_: FastAPI):
    yield
    await http_client.aclose()


app = FastAPI(title="Atrium Local Gateway", lifespan=lifespan)

# Auth uses Authorization: Bearer tokens (no cookies), so a wildcard origin is safe here.
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
    expose_headers=[
        "Content-Range",
        "Range-Unit",
        "Content-Location",
        "Location",
        "Preference-Applied",
    ],
)


# ---------------------------------------------------------------------------
# Auth
# ---------------------------------------------------------------------------
class LoginBody(BaseModel):
    username: str = Field(min_length=1, max_length=64)
    password: str = Field(min_length=1, max_length=256)


# Brute-force protection: 5 failed attempts per 5 minutes per (client IP, username)
MAX_FAILS = 5
WINDOW_SECONDS = 300
_failed: dict[str, deque] = defaultdict(deque)


def _rate_key(request: Request, username: str) -> str:
    ip = request.client.host if request.client else "unknown"
    return f"{ip}|{username.strip().lower()}"


def _prune(key: str) -> deque:
    q = _failed[key]
    cutoff = time.time() - WINDOW_SECONDS
    while q and q[0] < cutoff:
        q.popleft()
    if not q:
        _failed.pop(key, None)
        return deque()
    return q


@app.post("/auth/v1/login")
async def login(body: LoginBody, request: Request):
    key = _rate_key(request, body.username)
    q = _prune(key)
    if len(q) >= MAX_FAILS:
        retry_after = max(1, int(q[0] + WINDOW_SECONDS - time.time()))
        return JSONResponse(
            status_code=429,
            headers={"Retry-After": str(retry_after)},
            content={
                "error": "too_many_attempts",
                "message": f"Too many failed attempts. Try again in {retry_after} seconds.",
                "retry_after": retry_after,
            },
        )

    try:
        resp = await http_client.post(
            f"{POSTGREST_URL}/rpc/auth_verify_login",
            headers={"Authorization": f"Bearer {issue_service_token()}", "Content-Type": "application/json"},
            json={"p_username": body.username, "p_password": body.password},
        )
    except httpx.HTTPError:
        raise HTTPException(status_code=503, detail="Database service is unavailable")

    if resp.status_code != 200:
        raise HTTPException(status_code=503, detail="Login service error")

    rows = resp.json()
    if not rows:
        _failed[key].append(time.time())
        return JSONResponse(
            status_code=401,
            content={"error": "invalid_credentials", "message": "Invalid username or password"},
        )

    _failed.pop(key, None)
    user = rows[0]
    token, exp = issue_user_token(user["user_id"], user["user_name"], user["user_role"])
    return {
        "access_token": token,
        "token_type": "bearer",
        "expires_at": exp,
        "user": {
            "id": user["user_id"],
            "username": user["user_name"],
            "display_name": user["user_display_name"],
            "role": user["user_role"],
        },
    }


def require_user(request: Request) -> dict:
    claims = decode_token(bearer_token(request.headers.get("authorization")) or "")
    if claims is None:
        raise HTTPException(status_code=401, detail="Not authenticated")
    return claims


@app.get("/auth/v1/me")
async def me(claims: dict = Depends(require_user)):
    return {
        "id": claims["sub"],
        "username": claims.get("username"),
        "role": claims.get("app_role"),
        "expires_at": claims["exp"],
    }


@app.get("/health")
async def health():
    return {"status": "online"}


# ---------------------------------------------------------------------------
# PostgREST proxy (/rest/v1/*)
# ---------------------------------------------------------------------------
HOP_BY_HOP_HEADERS = {
    "connection",
    "keep-alive",
    "proxy-authenticate",
    "proxy-authorization",
    "te",
    "trailers",
    "transfer-encoding",
    "upgrade",
    "host",
    "content-length",
}


@app.api_route(
    "/rest/v1/{subpath:path}",
    methods=["GET", "POST", "PUT", "PATCH", "DELETE", "HEAD"],
)
async def proxy_postgrest(subpath: str, request: Request):
    target_url = f"{POSTGREST_URL}/{subpath}"
    if request.url.query:
        target_url = f"{target_url}?{request.url.query}"

    forward_headers = {
        k: v for k, v in request.headers.items() if k.lower() not in HOP_BY_HOP_HEADERS
    }
    upstream = await http_client.request(
        method=request.method,
        url=target_url,
        headers=forward_headers,
        content=await request.body(),
    )
    resp_headers = {
        k: v
        for k, v in upstream.headers.items()
        if k.lower() not in HOP_BY_HOP_HEADERS and k.lower() != "content-encoding"
    }
    return Response(content=upstream.content, status_code=upstream.status_code, headers=resp_headers)


# ---------------------------------------------------------------------------
# Storage (/storage/v1/*)
# ---------------------------------------------------------------------------
def _bucket_name(bucket_id: str) -> str:
    if not bucket_id or any(c in bucket_id for c in "/\\") or bucket_id in (".", ".."):
        raise HTTPException(status_code=400, detail="Invalid bucket name")
    return bucket_id


def _safe_path(bucket_id: str, object_path: str = "") -> Path:
    root = STORAGE_ROOT.resolve()
    bucket_dir = (root / _bucket_name(bucket_id)).resolve()
    if bucket_dir.parent != root:
        raise HTTPException(status_code=400, detail="Invalid bucket name")
    if not object_path:
        return bucket_dir
    target = (bucket_dir / object_path).resolve()
    if bucket_dir != target and bucket_dir not in target.parents:
        raise HTTPException(status_code=400, detail="Invalid object path")
    return target


def _bucket_json(name: str) -> dict:
    return {
        "id": name,
        "name": name,
        "owner": "",
        "public": True,
        "created_at": "2026-01-01T00:00:00Z",
        "updated_at": "2026-01-01T00:00:00Z",
    }


@app.get("/storage/v1/bucket")
async def list_buckets(_: dict = Depends(require_user)):
    return [_bucket_json(p.name) for p in STORAGE_ROOT.iterdir() if p.is_dir()]


@app.get("/storage/v1/bucket/{bucket_id}")
async def get_bucket(bucket_id: str, _: dict = Depends(require_user)):
    if not _safe_path(bucket_id).exists():
        return JSONResponse(
            status_code=404,
            content={"statusCode": "404", "error": "Bucket not found", "message": "Bucket not found"},
        )
    return _bucket_json(bucket_id)


@app.post("/storage/v1/bucket")
async def create_bucket(request: Request, _: dict = Depends(require_user)):
    payload = await request.json()
    bucket_id = payload.get("id") or payload.get("name")
    if not bucket_id:
        raise HTTPException(status_code=400, detail="Missing bucket id")
    _safe_path(bucket_id).mkdir(parents=True, exist_ok=True)
    return {"name": bucket_id}


@app.put("/storage/v1/bucket/{bucket_id}")
async def update_bucket(bucket_id: str, _: dict = Depends(require_user)):
    _safe_path(bucket_id).mkdir(parents=True, exist_ok=True)
    return {"message": "Successfully updated"}


def _resolve_existing_file(bucket_id: str, object_path: str) -> Path:
    target = _safe_path(bucket_id, object_path)
    if target.is_file():
        return target
    # Tolerate double-prefixed paths such as photos/photos/foo.jpg
    parts = object_path.strip("/").split("/")
    if len(parts) >= 2 and parts[0] == parts[1]:
        alt = _safe_path(bucket_id, "/".join(parts[1:]))
        if alt.is_file():
            return alt
    raise HTTPException(status_code=404, detail="Object not found")


# Public reads stay open so <img src="..."> works without headers.
@app.api_route("/storage/v1/object/public/{bucket_id}/{object_path:path}", methods=["GET", "HEAD"])
@app.api_route("/storage/v1/render/image/public/{bucket_id}/{object_path:path}", methods=["GET", "HEAD"])
async def serve_public_object(bucket_id: str, object_path: str):
    file_path = _resolve_existing_file(bucket_id, object_path)
    media_type, _ = mimetypes.guess_type(str(file_path))
    return FileResponse(file_path, media_type=media_type or "application/octet-stream")


@app.delete("/storage/v1/object/{bucket_id}")
async def remove_objects(bucket_id: str, request: Request, _: dict = Depends(require_user)):
    payload = await request.json()
    removed = []
    for rel in payload.get("prefixes") or []:
        target = _safe_path(bucket_id, rel)
        if target.is_file():
            target.unlink()
            removed.append({"name": rel})
    return removed


@app.api_route("/storage/v1/object/{bucket_id}/{object_path:path}", methods=["POST", "PUT", "GET", "HEAD", "DELETE"])
async def handle_object(bucket_id: str, object_path: str, request: Request, _: dict = Depends(require_user)):
    if request.method in ("GET", "HEAD"):
        file_path = _resolve_existing_file(bucket_id, object_path)
        media_type, _ = mimetypes.guess_type(str(file_path))
        return FileResponse(file_path, media_type=media_type or "application/octet-stream")

    if request.method == "DELETE":
        target = _safe_path(bucket_id, object_path)
        if target.is_file():
            target.unlink()
        return {"message": "Successfully deleted"}

    # POST / PUT upload
    declared = request.headers.get("content-length")
    if declared and declared.isdigit() and int(declared) > MAX_UPLOAD_BYTES:
        raise HTTPException(status_code=413, detail="File too large")

    _safe_path(bucket_id).mkdir(parents=True, exist_ok=True)
    target = _safe_path(bucket_id, object_path)
    target.parent.mkdir(parents=True, exist_ok=True)

    content_type = request.headers.get("content-type", "")
    file_bytes = b""
    if "multipart/form-data" in content_type:
        form = await request.form()
        uploaded = form.get("") or form.get("file")
        if uploaded is None:
            uploaded = next((v for v in form.values() if hasattr(v, "read")), None)
        if uploaded is not None and hasattr(uploaded, "read"):
            file_bytes = await uploaded.read()
        elif isinstance(uploaded, str):
            file_bytes = uploaded.encode("utf-8")
    else:
        file_bytes = await request.body()

    if len(file_bytes) > MAX_UPLOAD_BYTES:
        raise HTTPException(status_code=413, detail="File too large")

    target.write_bytes(file_bytes)
    return {"Id": str(uuid.uuid4()), "Key": f"{bucket_id}/{object_path.lstrip('/')}"}


if __name__ == "__main__":
    print(f"Starting Atrium local gateway on http://0.0.0.0:{GATEWAY_PORT}")
    uvicorn.run(app, host="0.0.0.0", port=GATEWAY_PORT)
