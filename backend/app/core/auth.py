import hashlib
import hmac
import secrets

from fastapi import Header, HTTPException

from app.config import settings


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
