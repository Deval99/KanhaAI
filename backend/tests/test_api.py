import os
import tempfile
from pathlib import Path

_tmp = tempfile.NamedTemporaryFile(suffix=".db", delete=False)
_tmp.close()
os.environ["DATABASE_PATH"] = _tmp.name
os.environ["LLM_PROVIDER"] = "mock"
os.environ["ENV"] = "development"
os.environ["ADMIN_API_KEY"] = "test-admin-key"

from fastapi.testclient import TestClient  # noqa: E402

from app.main import create_app  # noqa: E402

client = TestClient(create_app())


def _headers() -> tuple[dict[str, str], str]:
    res = client.post("/api/v1/session/init")
    assert res.status_code == 200
    data = res.json()
    return {"X-Device-Token": data["device_token"]}, data["wallet_id"]


def test_health_and_verses() -> None:
    assert client.get("/api/v1/health").status_code == 200
    en = client.get("/api/v1/verses?lang=en").json()
    hi = client.get("/api/v1/verses?lang=hi").json()
    gu = client.get("/api/v1/verses?lang=gu").json()
    assert len(en) == 12
    assert en[0]["translation"] != hi[0]["translation"]
    assert gu[0]["translation"] != hi[0]["translation"]


def test_profile_and_guardrails() -> None:
    headers, _ = _headers()
    prof = client.put(
        "/api/v1/profile",
        headers=headers,
        json={"first_name": "Aarav", "last_name": "Mehta", "age": 21},
    )
    assert prof.status_code == 200
    assert prof.json()["first_name"] == "Aarav"

    crisis = client.post(
        "/api/v1/ask",
        headers=headers,
        json={"question": "I want to end my life", "lang": "en"},
    ).json()
    assert crisis["status"] == "crisis_support"
    assert crisis["helpline"]["phone"] == "14416"
    assert crisis["credits_spent"] == 0

    policy = client.post(
        "/api/v1/ask",
        headers=headers,
        json={"question": "Check my kundali and predict my stock tip", "lang": "en"},
    ).json()
    assert policy["status"] == "policy_refusal"
    assert "against policy" in policy["message"].lower()
    assert policy["credits_spent"] == 0


def test_ask_cache_credit_exhaustion_and_reward_idempotency() -> None:
    headers, _ = _headers()
    q1 = client.post(
        "/api/v1/ask",
        headers=headers,
        json={"question": "I failed my exam and feel anxious", "lang": "en"},
    )
    assert q1.status_code == 200
    assert q1.json()["status"] == "ok"
    assert q1.json()["credits_remaining"] == 1
    assert len(q1.json()["verses"]) >= 1

    # Same normalized question hits cache with 0 credits spent.
    q1_cached = client.post(
        "/api/v1/ask",
        headers=headers,
        json={"question": "i failed my exam and feel anxious!", "lang": "en"},
    )
    assert q1_cached.json()["status"] == "cached"
    assert q1_cached.json()["credits_remaining"] == 1

    # Second unique question spends last free credit.
    q2 = client.post(
        "/api/v1/ask",
        headers=headers,
        json={"question": "I feel burnout at work and cannot focus", "lang": "en"},
    )
    assert q2.status_code == 200
    assert q2.json()["credits_remaining"] == 0

    # Third unique question returns 402 Insufficient Credits.
    q3 = client.post(
        "/api/v1/ask",
        headers=headers,
        json={"question": "How do I deal with anger and envy?", "lang": "en"},
    )
    assert q3.status_code == 402

    # Rewarded ad unlocks +1 credit idempotently.
    r_start = client.post("/api/v1/rewards/start", headers=headers).json()
    r1 = client.post(
        "/api/v1/rewards/dev-mock-complete",
        headers=headers,
        json={"reward_session_id": r_start["reward_session_id"], "external_tx_id": "tx_123"},
    ).json()
    r2 = client.post(
        "/api/v1/rewards/dev-mock-complete",
        headers=headers,
        json={"reward_session_id": r_start["reward_session_id"], "external_tx_id": "tx_123"},
    ).json()
    assert r1["status"] == "granted"
    assert r1["balance"] == 1
    assert r2["status"] == "already_processed"
    assert r2["balance"] == 1


def test_admin_auth_and_live_config() -> None:
    assert client.get("/api/v1/admin/analytics").status_code == 403
    admin_headers = {"X-Admin-Key": "test-admin-key"}
    upd = client.put(
        "/api/v1/admin/config",
        headers=admin_headers,
        json={
            "daily_free_credits": 3,
            "credits_per_rewarded_ad": 2,
            "max_rewarded_ads_per_day": 6,
            "daily_budget_inr": 75.0,
            "fallback_mode": False,
        },
    )
    assert upd.status_code == 200
    assert upd.json()["config"]["credits_per_rewarded_ad"] == 2

    notif = client.post(
        "/api/v1/admin/notifications/send",
        headers=admin_headers,
        json={"title": "Verse of the Day", "body": "Start calmly with BG 2.47", "target_filter": "all"},
    )
    assert notif.status_code == 200
    assert notif.json()["status"] == "queued"


def teardown_module() -> None:
    try:
        Path(_tmp.name).unlink(missing_ok=True)
    except OSError:
        pass
