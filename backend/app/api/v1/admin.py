from fastapi import APIRouter, Depends

from app.core.auth import require_admin
from app.db.store import store
from app.models import AdminConfigUpdate, AdminNotificationRequest

router = APIRouter(prefix="/admin", dependencies=[Depends(require_admin)])


@router.get("/analytics")
def admin_analytics() -> dict:
    return {
        "analytics": store.get_analytics(),
        "config": store.get_config(),
    }


@router.get("/config")
def get_admin_config() -> dict:
    return store.get_config()


@router.put("/config")
def update_admin_config(body: AdminConfigUpdate) -> dict:
    updated = store.update_config(body.model_dump())
    return {"status": "updated", "config": updated}


@router.post("/notifications/send")
def send_admin_notification(body: AdminNotificationRequest) -> dict:
    # Prototype logs the broadcast; wire firebase-admin FCM V1 messaging here once configured.
    target_count = store.log_notification(body.title, body.body, body.target_filter)
    return {
        "status": "queued",
        "registered_devices": target_count,
        "target_filter": body.target_filter,
        "note": "Connect FCM Service Account JSON to deliver live pushes.",
    }
