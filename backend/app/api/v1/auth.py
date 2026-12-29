from fastapi import APIRouter, Depends, HTTPException

from app.config import settings
from app.core.auth import (
    generate_reset_token,
    generate_wallet_id,
    hash_password,
    hash_reset_token,
    require_wallet_id,
    sign_device_token,
    verify_password,
)
from app.db.store import store
from app.models import (
    AuthResponse,
    ChangePasswordRequest,
    ForgotPasswordRequest,
    LoginRequest,
    RegisterRequest,
    ResetPasswordRequest,
)

router = APIRouter(prefix="/auth")


@router.post("/register", response_model=AuthResponse)
def register(body: RegisterRequest) -> AuthResponse:
    wallet_id = generate_wallet_id()
    pw_hash = hash_password(body.password)
    try:
        w = store.create_email_account(
            wallet_id=wallet_id,
            first_name=body.first_name,
            last_name=body.last_name,
            email=body.email,
            password_hash=pw_hash,
        )
    except ValueError as exc:
        raise HTTPException(status_code=409, detail=str(exc)) from exc

    return AuthResponse(
        device_token=sign_device_token(w["wallet_id"]),
        wallet_id=w["wallet_id"],
        first_name=w["first_name"] or "",
        last_name=w["last_name"] or "",
        email=w["email"] or body.email,
        balance=w["balance"],
    )


@router.post("/login", response_model=AuthResponse)
def login(body: LoginRequest) -> AuthResponse:
    w = store.get_wallet_by_email(body.email)
    if not w or not verify_password(body.password, w.get("password_hash")):
        raise HTTPException(status_code=401, detail="Invalid email or password.")

    w = store.ensure_wallet(w["wallet_id"])
    return AuthResponse(
        device_token=sign_device_token(w["wallet_id"]),
        wallet_id=w["wallet_id"],
        first_name=w["first_name"] or "",
        last_name=w["last_name"] or "",
        email=w["email"] or body.email,
        balance=w["balance"],
    )


@router.post("/forgot-password")
def forgot_password(body: ForgotPasswordRequest) -> dict:
    w = store.get_wallet_by_email(body.email)
    if not w:
        return {
            "status": "ok",
            "message": "If an account exists for this email, a reset token has been generated.",
        }

    token, token_hash, expires_at = generate_reset_token(ttl_minutes=15)
    store.set_reset_token(w["wallet_id"], token_hash, expires_at)

    # Return the token directly outside production until email delivery is wired up.
    payload: dict = {
        "status": "ok",
        "message": "If an account exists for this email, a reset token has been generated.",
    }
    if not settings.is_production:
        payload["reset_token"] = token
        payload["expires_in_minutes"] = 15
        payload["message"] = "Reset token generated (dev mode — email delivery not enabled yet)."
    return payload


@router.post("/reset-password")
def reset_password(body: ResetPasswordRequest) -> dict:
    token_hash = hash_reset_token(body.reset_token)
    new_hash = hash_password(body.new_password)
    ok = store.reset_password_with_token(body.email, token_hash, new_hash)
    if not ok:
        raise HTTPException(status_code=400, detail="Invalid or expired reset token.")
    return {
        "status": "password_reset",
        "message": "Password updated successfully. You can now log in.",
    }


@router.post("/change-password")
def change_password(
    body: ChangePasswordRequest,
    wallet_id: str = Depends(require_wallet_id),
) -> dict:
    w = store.ensure_wallet(wallet_id)
    if not verify_password(body.current_password, w.get("password_hash")):
        raise HTTPException(status_code=401, detail="Current password is incorrect.")
    store.update_password(wallet_id, hash_password(body.new_password))
    return {"status": "password_updated", "message": "Password changed successfully."}
