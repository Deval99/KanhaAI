import secrets

from fastapi import APIRouter, Depends, HTTPException

from app.config import settings
from app.core.auth import require_wallet_id
from app.db.store import store
from app.models import RewardCompleteRequest, RewardStartResponse

router = APIRouter(prefix="/rewards")


@router.post("/start", response_model=RewardStartResponse)
def start_reward(wallet_id: str = Depends(require_wallet_id)) -> RewardStartResponse:
    try:
        session_id, credits, remaining = store.start_reward_session(wallet_id)
    except ValueError as exc:
        raise HTTPException(status_code=429, detail=str(exc)) from exc
    return RewardStartResponse(
        reward_session_id=session_id,
        credits_to_grant=credits,
        ads_remaining_today=remaining,
    )


@router.post("/ssv-callback")
def ssv_callback(body: RewardCompleteRequest) -> dict:
    # Production must verify AdMob's ECDSA signature over query params before granting credits.
    if not body.external_tx_id:
        raise HTTPException(status_code=400, detail="external_tx_id is required for SSV")
    try:
        granted, credits, balance = store.complete_reward(body.reward_session_id, body.external_tx_id)
    except LookupError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
    return {
        "status": "granted" if granted else "already_processed",
        "credits_granted": credits,
        "balance": balance,
    }


@router.post("/dev-mock-complete")
def dev_mock_complete(
    body: RewardCompleteRequest,
    wallet_id: str = Depends(require_wallet_id),
) -> dict:
    if settings.is_production:
        raise HTTPException(status_code=403, detail="Mock reward completion is disabled in production")
    tx_id = body.external_tx_id or f"mock_{secrets.token_hex(8)}"
    try:
        granted, credits, balance = store.complete_reward(body.reward_session_id, tx_id)
    except LookupError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
    return {
        "status": "granted" if granted else "already_processed",
        "credits_granted": credits,
        "balance": balance,
        "wallet_id": wallet_id,
    }
