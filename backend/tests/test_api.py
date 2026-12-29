import os
import sqlite3
import tempfile
from pathlib import Path

_tmp = tempfile.NamedTemporaryFile(suffix=".db", delete=False)
_tmp.close()
os.environ["DATABASE_PATH"] = _tmp.name
os.environ["LLM_PROVIDER"] = "mock"
os.environ["ENV"] = "development"
os.environ["ADMIN_API_KEY"] = "test-admin-key"

from fastapi.testclient import TestClient  # noqa: E402

from app.db.schema import seed_database  # noqa: E402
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
    assert len(en) >= 12
    assert en[0]["translation"] != hi[0]["translation"]
    assert gu[0]["translation"] != hi[0]["translation"]
    chapters_en = client.get("/api/v1/chapters?lang=en").json()
    chapters_hi = client.get("/api/v1/chapters?lang=hi").json()
    assert len(chapters_en) == 18
    assert sum(c["verses_count"] for c in chapters_en) == 701
    assert chapters_en[0]["summary"] != chapters_hi[0]["summary"]


def test_email_auth_forgot_reset_and_change_password() -> None:
    reg = client.post(
        "/api/v1/auth/register",
        json={
            "first_name": "Aarav",
            "last_name": "Mehta",
            "email": "Aarav@Example.com",
            "password": "password123",
        },
    )
    assert reg.status_code == 200
    data = reg.json()
    assert data["email"] == "aarav@example.com"
    assert data["balance"] == 2
    assert "age" not in data

    # Duplicate email returns 409.
    dup = client.post(
        "/api/v1/auth/register",
        json={
            "first_name": "Aarav",
            "last_name": "Two",
            "email": "aarav@example.com",
            "password": "password123",
        },
    )
    assert dup.status_code == 409

    # Wrong password rejected.
    bad_login = client.post(
        "/api/v1/auth/login",
        json={"email": "aarav@example.com", "password": "wrongpassword"},
    )
    assert bad_login.status_code == 401

    # Valid login succeeds.
    login = client.post(
        "/api/v1/auth/login",
        json={"email": "aarav@example.com", "password": "password123"},
    )
    assert login.status_code == 200
    headers = {"X-Device-Token": login.json()["device_token"]}

    # Forgot password generates a single-use reset token in dev mode.
    fp = client.post("/api/v1/auth/forgot-password", json={"email": "aarav@example.com"})
    assert fp.status_code == 200
    reset_token = fp.json()["reset_token"]
    assert reset_token

    # Reset password works and invalidates token.
    rp = client.post(
        "/api/v1/auth/reset-password",
        json={
            "email": "aarav@example.com",
            "reset_token": reset_token,
            "new_password": "newpassword456",
        },
    )
    assert rp.status_code == 200

    reused = client.post(
        "/api/v1/auth/reset-password",
        json={
            "email": "aarav@example.com",
            "reset_token": reset_token,
            "new_password": "anotherpassword789",
        },
    )
    assert reused.status_code == 400

    # Old password fails; new password works.
    assert (
        client.post(
            "/api/v1/auth/login",
            json={"email": "aarav@example.com", "password": "password123"},
        ).status_code
        == 401
    )
    assert (
        client.post(
            "/api/v1/auth/login",
            json={"email": "aarav@example.com", "password": "newpassword456"},
        ).status_code
        == 200
    )

    # Authenticated change-password works.
    bad_chg = client.post(
        "/api/v1/auth/change-password",
        headers=headers,
        json={"current_password": "wrong", "new_password": "finalpassword999"},
    )
    assert bad_chg.status_code == 401
    ok_chg = client.post(
        "/api/v1/auth/change-password",
        headers=headers,
        json={"current_password": "newpassword456", "new_password": "finalpassword999"},
    )
    assert ok_chg.status_code == 200
    assert (
        client.post(
            "/api/v1/auth/login",
            json={"email": "aarav@example.com", "password": "finalpassword999"},
        ).status_code
        == 200
    )


def test_wallets_migration_drops_age_and_adds_email_columns() -> None:
    legacy_tmp = tempfile.NamedTemporaryFile(suffix=".db", delete=False)
    legacy_tmp.close()
    try:
        conn = sqlite3.connect(legacy_tmp.name)
        conn.execute(
            """
            CREATE TABLE wallets (
                wallet_id TEXT PRIMARY KEY,
                first_name TEXT,
                last_name TEXT,
                age INTEGER,
                balance INTEGER NOT NULL DEFAULT 0,
                daily_free_granted_date TEXT,
                push_token TEXT,
                updated_at TEXT NOT NULL
            )
            """
        )
        conn.execute(
            "INSERT INTO wallets VALUES ('w_old', 'Meera', 'Shah', 24, 2, '2026-01-01', NULL, '2026-01-01T00:00:00Z')"
        )
        conn.commit()
        seed_database(conn)
        cols = {row[1] for row in conn.execute("PRAGMA table_info(wallets)").fetchall()}
        conn.close()
        assert "age" not in cols
        assert {"auth_type", "email", "password_hash", "reset_token_hash", "reset_token_expires_at"}.issubset(cols)
    finally:
        Path(legacy_tmp.name).unlink(missing_ok=True)


def test_profile_and_guardrails() -> None:
    headers, _ = _headers()
    prof = client.put(
        "/api/v1/profile",
        headers=headers,
        json={"first_name": "Aarav", "last_name": "Mehta", "email": "profile@example.com"},
    )
    assert prof.status_code == 200
    assert prof.json()["first_name"] == "Aarav"
    assert prof.json()["email"] == "profile@example.com"
    assert "age" not in prof.json()

    fetched = client.get("/api/v1/profile", headers=headers)
    assert fetched.status_code == 200
    assert fetched.json()["email"] == "profile@example.com"
    assert "age" not in fetched.json()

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
