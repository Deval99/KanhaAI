import secrets
import time

from fastapi import APIRouter, Depends, HTTPException

from app.ai.advisor import generate_advice, verify_citations
from app.config import settings
from app.core.auth import require_wallet_id
from app.core.guardrails import age_group_from_age, triage_question
from app.db.store import normalize_query, query_hash, store
from app.models import AskRequest, AskResponse, HydratedVerse
from app.rag.retriever import retrieve_hybrid

router = APIRouter()


def _hydrate_verses(ids: list[str], all_verses: list[dict], lang: str) -> list[HydratedVerse]:
    by_id = {v["id"]: v for v in all_verses}
    out: list[HydratedVerse] = []
    for vid in ids:
        v = by_id.get(vid)
        if not v:
            continue
        out.append(
            HydratedVerse(
                id=v["id"],
                chapter=v["chapter"],
                verse=v["verse"],
                sanskrit=v["sanskrit"],
                transliteration=v["transliteration"],
                translation=v["translations"].get(lang) or v["translations"].get("en", ""),
                source_name=v["source_name"],
                themes=v["themes"],
            )
        )
    return out


@router.post("/ask", response_model=AskResponse)
async def ask_kanha(
    body: AskRequest,
    wallet_id: str = Depends(require_wallet_id),
) -> AskResponse:
    started = time.perf_counter()
    req_id = f"req_{secrets.token_hex(6)}"
    wallet = store.ensure_wallet(wallet_id)

    # 1. Safety & BG-only policy triage (always runs before cache/LLM, ₹0 cost).
    triage = triage_question(body.question, body.lang)
    if triage.category == "crisis":
        store.log_usage(req_id, wallet_id, "crisis_support", body.lang, latency_ms=int((time.perf_counter() - started) * 1000))
        return AskResponse(
            status="crisis_support",
            message=triage.message,
            helpline=triage.helpline,
            credits_remaining=wallet["balance"],
            credits_spent=0,
            request_id=req_id,
        )
    if triage.category == "policy_refusal":
        store.log_usage(req_id, wallet_id, "policy_refusal", body.lang, latency_ms=int((time.perf_counter() - started) * 1000))
        return AskResponse(
            status="policy_refusal",
            message=triage.message,
            credits_remaining=wallet["balance"],
            credits_spent=0,
            request_id=req_id,
        )

    # 2. Exact normalized cache (0 AI cost, 0 Wisdom Credits spent).
    norm = normalize_query(body.question)
    q_hash = query_hash(norm, body.lang, body.mode)
    cached = store.get_cached(q_hash)
    if cached:
        store.log_usage(req_id, wallet_id, "cached", body.lang, latency_ms=int((time.perf_counter() - started) * 1000), topic_slug=cached.get("topic_slug"))
        return AskResponse(
            **{**cached, "status": "cached", "credits_remaining": wallet["balance"], "credits_spent": 0, "request_id": req_id}
        )

    all_verses = store.get_verses()
    retrieved = retrieve_hybrid(body.question, all_verses, top_k=4)

    # 3. INR daily budget circuit breaker & manual fallback override.
    cfg = store.get_config()
    budget_limit = float(cfg.get("daily_budget_inr", 50.0))
    if bool(cfg.get("fallback_mode", False)) or store.today_spend_inr() >= budget_limit:
        hydrated = _hydrate_verses([v["id"] for v in retrieved[:2]], all_verses, body.lang)
        store.log_usage(req_id, wallet_id, "retrieval_only", body.lang, latency_ms=int((time.perf_counter() - started) * 1000))
        return AskResponse(
            status="retrieval_only",
            message="Live AI replies are resting for today. Here are the closest Bhagavad Gita verses for free.",
            verses=hydrated,
            credits_remaining=wallet["balance"],
            credits_spent=0,
            request_id=req_id,
        )

    # 4. Atomic Wisdom Credit deduction; refund automatically if LLM generation fails.
    if not store.spend_credit(wallet_id, req_id):
        raise HTTPException(
            status_code=402,
            detail={
                "code": "INSUFFICIENT_CREDITS",
                "message": "You have used today's free Wisdom Credits. Watch a short ad or wait until 12:00 AM IST.",
                "credits_remaining": 0,
            },
        )

    try:
        # Never pass first_name/last_name to the LLM; only coarse age group.
        age_group = age_group_from_age(wallet.get("age"))
        output, p_tok, c_tok = await generate_advice(body.question, retrieved, body.lang, body.mode, age_group)
    except Exception as exc:
        store.refund_credit(wallet_id, req_id)
        raise HTTPException(status_code=502, detail=f"AI service temporarily unavailable: {exc}") from exc

    verified_ids = verify_citations(output, retrieved)
    hydrated = _hydrate_verses(verified_ids, all_verses, body.lang)
    new_balance = store.ensure_wallet(wallet_id)["balance"]
    latency = int((time.perf_counter() - started) * 1000)

    store.log_usage(
        req_id,
        wallet_id,
        "ok",
        body.lang,
        prompt_tokens=p_tok,
        completion_tokens=c_tok,
        cost_inr=settings.estimated_cost_per_call_inr,
        latency_ms=latency,
        topic_slug=output.topic_slug,
    )

    resp_payload = {
        "status": "ok",
        "advice": output.advice,
        "one_step": output.one_step,
        "verses": [v.model_dump() for v in hydrated],
        "topic_slug": output.topic_slug,
        "message": "",
        "helpline": None,
        "credits_remaining": new_balance,
        "credits_spent": 1,
        "request_id": req_id,
    }
    store.set_cached(q_hash, norm, body.lang, body.mode, resp_payload)
    return AskResponse(**resp_payload)
