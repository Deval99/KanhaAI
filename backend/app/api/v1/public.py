from datetime import date

from fastapi import APIRouter, Depends, HTTPException, Query

from app.core.auth import generate_wallet_id, require_wallet_id, sign_device_token
from app.db.store import store
from app.models import FeedbackRequest, Lang, ProfileUpdate, PushTokenRequest

router = APIRouter()


@router.get("/health")
def health() -> dict:
    return {"status": "ok", "service": "kanha-ai-backend"}


@router.get("/metrics/public")
def public_metrics() -> dict:
    analytics = store.get_analytics()
    return {
        "verses_indexed": len(store.get_verses()),
        "cache_hit_pct": analytics["cache_hit_pct"],
        "total_requests": analytics["total_requests"],
    }


@router.post("/session/init")
def init_session() -> dict:
    wallet_id = generate_wallet_id()
    wallet = store.ensure_wallet(wallet_id)
    return {
        "device_token": sign_device_token(wallet_id),
        "wallet_id": wallet_id,
        "balance": wallet["balance"],
    }


@router.get("/profile")
def get_profile(wallet_id: str = Depends(require_wallet_id)) -> dict:
    w = store.ensure_wallet(wallet_id)
    return {
        "wallet_id": w["wallet_id"],
        "first_name": w["first_name"] or "",
        "last_name": w["last_name"] or "",
        "email": w.get("email") or "",
        "balance": w["balance"],
    }


@router.put("/profile")
def update_profile(body: ProfileUpdate, wallet_id: str = Depends(require_wallet_id)) -> dict:
    try:
        w = store.update_profile(wallet_id, body.first_name, body.last_name, body.email)
    except ValueError as exc:
        raise HTTPException(status_code=409, detail=str(exc)) from exc
    return {
        "wallet_id": w["wallet_id"],
        "first_name": w["first_name"] or "",
        "last_name": w["last_name"] or "",
        "email": w.get("email") or "",
        "balance": w["balance"],
    }


@router.get("/wallet")
def get_wallet(wallet_id: str = Depends(require_wallet_id)) -> dict:
    w = store.ensure_wallet(wallet_id)
    cfg = store.get_config()
    watched = store.ads_watched_today(wallet_id)
    max_ads = int(cfg.get("max_rewarded_ads_per_day", 5))
    return {
        "balance": w["balance"],
        "daily_free_credits": int(cfg.get("daily_free_credits", 2)),
        "credits_per_rewarded_ad": int(cfg.get("credits_per_rewarded_ad", 1)),
        "ads_remaining_today": max(0, max_ads - watched),
        "reset_note": "Resets daily at 12:00 AM IST",
    }


@router.post("/notifications/token")
def register_push_token(body: PushTokenRequest, wallet_id: str = Depends(require_wallet_id)) -> dict:
    store.set_push_token(wallet_id, body.token)
    return {"status": "registered"}


@router.get("/verses")
def list_verses(
    chapter: int | None = Query(default=None, ge=1, le=18),
    lang: Lang = "en",
) -> list[dict]:
    items = store.get_verses()
    if chapter is not None:
        items = [v for v in items if v["chapter"] == chapter]
    return [
        {
            "id": v["id"],
            "chapter": v["chapter"],
            "verse": v["verse"],
            "sanskrit": v["sanskrit"],
            "transliteration": v["transliteration"],
            "translation": v["translations"].get(lang) or v["translations"].get("en", ""),
            "themes": v["themes"],
            "source_name": v["source_name"],
        }
        for v in items
    ]


@router.get("/verses/{chapter}/{verse}")
def get_single_verse(chapter: int, verse: int, lang: Lang = "en") -> dict:
    target = f"BG-{chapter}.{verse}"
    for v in store.get_verses():
        if v["id"] == target:
            return {
                "id": v["id"],
                "chapter": v["chapter"],
                "verse": v["verse"],
                "sanskrit": v["sanskrit"],
                "transliteration": v["transliteration"],
                "translation": v["translations"].get(lang) or v["translations"].get("en", ""),
                "themes": v["themes"],
                "source_name": v["source_name"],
            }
    raise HTTPException(status_code=404, detail="Verse not found")


@router.get("/chapters")
def list_chapters(lang: Lang = "en") -> list[dict]:
    return [
        {
            "chapter_number": c["chapter_number"],
            "name": c["name"],
            "name_transliterated": c["name_transliterated"],
            "name_meaning": c["name_meaning"],
            "verses_count": c["verses_count"],
            "summary": c.get("summary", {}).get(lang) or c.get("summary", {}).get("en", ""),
        }
        for c in store.get_chapters()
    ]


@router.get("/topics")
def list_topics(lang: Lang = "en") -> list[dict]:
    return [
        {
            "slug": t["slug"],
            "title": t["title"].get(lang) or t["title"]["en"],
            "description": t["description"].get(lang) or t["description"]["en"],
            "verse_ids": t["verse_ids"],
        }
        for t in store.get_topics()
    ]


@router.get("/daily")
def verse_of_the_day(lang: Lang = "en") -> dict:
    verses = store.get_verses()
    idx = date.today().toordinal() % len(verses)
    v = verses[idx]
    return {
        "id": v["id"],
        "chapter": v["chapter"],
        "verse": v["verse"],
        "sanskrit": v["sanskrit"],
        "transliteration": v["transliteration"],
        "translation": v["translations"].get(lang) or v["translations"].get("en", ""),
        "themes": v["themes"],
        "source_name": v["source_name"],
    }


@router.post("/feedback")
def submit_feedback(body: FeedbackRequest) -> dict:
    store.add_feedback(body.request_id, body.rating, body.comment)
    return {"status": "saved"}
