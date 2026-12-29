import hashlib
import hmac
import secrets
from datetime import datetime, timedelta, timezone

from fastapi import Header, HTTPException

from app.config import settings

_PBKDF2_ITERATIONS = 200_000


def sign_device_token(wallet_id: str) -> str:
    sig = hmac.new(
        settings.device_token_secret.encode(),
        wallet_id.encode(),
        hashlib.sha256,
    ).hexdigest()[:32]
    return f"{wallet_id}.{sig}"


def verify_device_token(token: str) -> str | None:
    if "." not in token:
        return None
    wallet_id, sig = token.rsplit(".", 1)
    expected = hmac.new(
        settings.device_token_secret.encode(),
        wallet_id.encode(),
        hashlib.sha256,
    ).hexdigest()[:32]
    if hmac.compare_digest(sig, expected):
        return wallet_id
    return None


def generate_wallet_id() -> str:
    return f"w_{secrets.token_hex(12)}"


def hash_password(password: str) -> str:
    salt = secrets.token_bytes(16)
    dk = hashlib.pbkdf2_hmac("sha256", password.encode("utf-8"), salt, _PBKDF2_ITERATIONS)
    return f"pbkdf2_sha256${_PBKDF2_ITERATIONS}${salt.hex()}${dk.hex()}"


def verify_password(password: str, stored_hash: str | None) -> bool:
    if not stored_hash:
        return False
    parts = stored_hash.split("$")
    if len(parts) != 4 or parts[0] != "pbkdf2_sha256":
        return False
    _, iter_str, salt_hex, expected_hex = parts
    try:
        iterations = int(iter_str)
        salt = bytes.fromhex(salt_hex)
    except ValueError:
        return False
    dk = hashlib.pbkdf2_hmac("sha256", password.encode("utf-8"), salt, iterations)
    return hmac.compare_digest(dk.hex(), expected_hex)


def generate_reset_token(ttl_minutes: int = 15) -> tuple[str, str, str]:
    token = secrets.token_urlsafe(18)
    token_hash = hash_reset_token(token)
    expires_at = (datetime.now(timezone.utc) + timedelta(minutes=ttl_minutes)).isoformat()
    return token, token_hash, expires_at


def hash_reset_token(token: str) -> str:
    return hashlib.sha256(token.strip().encode("utf-8")).hexdigest()


def require_wallet_id(
    x_device_token: str | None = Header(default=None, alias="X-Device-Token"),
) -> str:
    if not x_device_token:
        raise HTTPException(status_code=401, detail="Missing X-Device-Token header")
    wallet_id = verify_device_token(x_device_token)
    if not wallet_id:
        raise HTTPException(status_code=401, detail="Invalid X-Device-Token")
    return wallet_id


def require_admin(
    x_admin_key: str | None = Header(default=None, alias="X-Admin-Key"),
) -> None:
    if not x_admin_key or not hmac.compare_digest(x_admin_key, settings.admin_api_key):
        raise HTTPException(status_code=403, detail="Invalid admin credentials")
