"""Shared JWT helpers for the local gateway and the face-recognition API.

The signing secret has a single source of truth: the `jwt-secret` line of
`.local-supabase/postgrest.conf` (PostgREST validates tokens with the same secret).
An environment variable JWT_SECRET overrides it.
"""
import os
import re
import time
from pathlib import Path
from typing import Optional

import jwt  # PyJWT

BASE_DIR = Path(__file__).resolve().parent.parent
POSTGREST_CONF = BASE_DIR / ".local-supabase" / "postgrest.conf"
ALGORITHM = "HS256"
SESSION_SECONDS = 12 * 60 * 60  # 12 hours


def load_jwt_secret() -> str:
    env = os.environ.get("JWT_SECRET")
    if env:
        return env
    try:
        text = POSTGREST_CONF.read_text(encoding="utf-8")
    except FileNotFoundError as exc:
        raise RuntimeError(f"Missing {POSTGREST_CONF}; cannot load JWT secret") from exc
    match = re.search(r'^\s*jwt-secret\s*=\s*"([^"]+)"', text, re.MULTILINE)
    if not match or len(match.group(1)) < 32:
        raise RuntimeError("jwt-secret in postgrest.conf is missing or shorter than 32 characters")
    return match.group(1)


JWT_SECRET = load_jwt_secret()


def issue_user_token(user_id: str, username: str, role: str) -> tuple[str, int]:
    """Token for a logged-in person. PostgREST switches to DB role `authenticated`."""
    now = int(time.time())
    exp = now + SESSION_SECONDS
    token = jwt.encode(
        {
            "role": "authenticated",
            "sub": user_id,
            "username": username,
            "app_role": role,
            "iss": "hostel-eye-local",
            "iat": now,
            "exp": exp,
        },
        JWT_SECRET,
        algorithm=ALGORITHM,
    )
    return token, exp


def issue_service_token() -> str:
    """Short-lived internal token the gateway uses to call auth_verify_login."""
    now = int(time.time())
    return jwt.encode(
        {"role": "service_role", "iss": "hostel-eye-local", "iat": now, "exp": now + 60},
        JWT_SECRET,
        algorithm=ALGORITHM,
    )


def decode_token(token: str) -> Optional[dict]:
    """Return claims for a valid, unexpired `authenticated` token, else None."""
    try:
        claims = jwt.decode(token, JWT_SECRET, algorithms=[ALGORITHM], options={"require": ["exp"]})
    except jwt.PyJWTError:
        return None
    if claims.get("role") != "authenticated" or not claims.get("sub"):
        return None
    return claims


def bearer_token(authorization_header: Optional[str]) -> Optional[str]:
    if not authorization_header:
        return None
    parts = authorization_header.split(None, 1)
    if len(parts) == 2 and parts[0].lower() == "bearer":
        return parts[1].strip()
    return None
