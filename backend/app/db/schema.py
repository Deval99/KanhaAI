import json
import sqlite3
from datetime import datetime, timedelta, timezone
from pathlib import Path

from app.config import settings

IST = timezone(timedelta(hours=5, minutes=30))


def today_ist() -> str:
    return datetime.now(IST).date().isoformat()


def now_iso() -> str:
    return datetime.now(timezone.utc).isoformat()


SCHEMA_SQL = """
CREATE TABLE IF NOT EXISTS verses (
    id TEXT PRIMARY KEY,
    chapter INTEGER NOT NULL,
    verse INTEGER NOT NULL,
    sanskrit TEXT NOT NULL,
    transliteration TEXT NOT NULL,
    themes_json TEXT NOT NULL,
    situations_json TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS verse_translations (
    verse_id TEXT NOT NULL,
    lang TEXT NOT NULL,
    translation TEXT NOT NULL,
    source_name TEXT NOT NULL,
    license TEXT NOT NULL,
    PRIMARY KEY (verse_id, lang),
    FOREIGN KEY (verse_id) REFERENCES verses(id)
);

CREATE TABLE IF NOT EXISTS topics (
    slug TEXT PRIMARY KEY,
    title_json TEXT NOT NULL,
    description_json TEXT NOT NULL,
    verse_ids_json TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS app_config (
    key TEXT PRIMARY KEY,
    value_json TEXT NOT NULL,
    updated_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS wallets (
    wallet_id TEXT PRIMARY KEY,
    auth_type TEXT NOT NULL DEFAULT 'email',
    first_name TEXT,
    last_name TEXT,
    email TEXT UNIQUE,
    password_hash TEXT,
    reset_token_hash TEXT,
    reset_token_expires_at TEXT,
    balance INTEGER NOT NULL DEFAULT 0,
    daily_free_granted_date TEXT,
    push_token TEXT,
    updated_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS credit_ledger (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    wallet_id TEXT NOT NULL,
    delta INTEGER NOT NULL,
    reason TEXT NOT NULL,
    ref_id TEXT UNIQUE NOT NULL,
    created_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS reward_events (
    reward_session_id TEXT PRIMARY KEY,
    wallet_id TEXT NOT NULL,
    external_tx_id TEXT UNIQUE,
    status TEXT NOT NULL,
    credits_granted INTEGER NOT NULL,
    created_at TEXT NOT NULL,
    verified_at TEXT
);

CREATE TABLE IF NOT EXISTS qa_cache (
    query_hash TEXT PRIMARY KEY,
    normalized_query TEXT NOT NULL,
    lang TEXT NOT NULL,
    mode TEXT NOT NULL,
    response_json TEXT NOT NULL,
    hit_count INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS usage_logs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    request_id TEXT NOT NULL,
    wallet_id TEXT,
    status TEXT NOT NULL,
    lang TEXT NOT NULL,
    prompt_tokens INTEGER NOT NULL DEFAULT 0,
    completion_tokens INTEGER NOT NULL DEFAULT 0,
    estimated_cost_inr REAL NOT NULL DEFAULT 0.0,
    latency_ms INTEGER NOT NULL DEFAULT 0,
    topic_slug TEXT,
    created_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS daily_budget (
    date_ist TEXT PRIMARY KEY,
    total_cost_inr REAL NOT NULL DEFAULT 0.0,
    total_requests INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS feedback (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    request_id TEXT NOT NULL,
    rating INTEGER NOT NULL,
    comment TEXT NOT NULL,
    created_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS notifications_log (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    title TEXT NOT NULL,
    body TEXT NOT NULL,
    target_filter TEXT NOT NULL,
    sent_count INTEGER NOT NULL,
    created_at TEXT NOT NULL
);
"""


def _migrate_wallets_table(conn: sqlite3.Connection) -> None:
    cols = {row[1] for row in conn.execute("PRAGMA table_info(wallets)").fetchall()}
    additions = {
        "auth_type": "TEXT NOT NULL DEFAULT 'email'",
        "email": "TEXT",
        "password_hash": "TEXT",
        "reset_token_hash": "TEXT",
        "reset_token_expires_at": "TEXT",
    }
    for col, spec in additions.items():
        if col not in cols:
            conn.execute(f"ALTER TABLE wallets ADD COLUMN {col} {spec}")
    if "age" in cols:
        conn.execute("ALTER TABLE wallets DROP COLUMN age")
    conn.execute(
        "CREATE UNIQUE INDEX IF NOT EXISTS idx_wallets_email ON wallets(email) WHERE email IS NOT NULL"
    )


def seed_database(conn: sqlite3.Connection) -> None:
    conn.executescript(SCHEMA_SQL)
    _migrate_wallets_table(conn)

    full_verses_path = Path(settings.data_dir) / "verses_full.json"
    sample_verses_path = Path(settings.data_dir) / "verses_sample.json"
    verses_path = full_verses_path if full_verses_path.exists() else sample_verses_path
    if verses_path.exists():
        verses = json.loads(verses_path.read_text(encoding="utf-8"))
        for v in verses:
            conn.execute(
                """
                INSERT OR IGNORE INTO verses (id, chapter, verse, sanskrit, transliteration, themes_json, situations_json)
                VALUES (?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    v["id"],
                    v["chapter"],
                    v["verse"],
                    v["sanskrit"],
                    v["transliteration"],
                    json.dumps(v["themes"], ensure_ascii=False),
                    json.dumps(v["life_situations"], ensure_ascii=False),
                ),
            )
            sources = v.get("sources", {})
            for lang, text in v["translations"].items():
                lang_src = sources.get(lang, {})
                source_name = lang_src.get("source_name", v["source_name"])
                license_name = lang_src.get("license", v["license"])
                conn.execute(
                    """
                    INSERT OR IGNORE INTO verse_translations (verse_id, lang, translation, source_name, license)
                    VALUES (?, ?, ?, ?, ?)
                    """,
                    (v["id"], lang, text, source_name, license_name),
                )

    topics_path = Path(settings.data_dir) / "topics_sample.json"
    if topics_path.exists():
        topics = json.loads(topics_path.read_text(encoding="utf-8"))
        for t in topics:
            conn.execute(
                """
                INSERT OR IGNORE INTO topics (slug, title_json, description_json, verse_ids_json)
                VALUES (?, ?, ?, ?)
                """,
                (
                    t["slug"],
                    json.dumps(t["title"], ensure_ascii=False),
                    json.dumps(t["description"], ensure_ascii=False),
                    json.dumps(t["verse_ids"]),
                ),
            )

    defaults = {
        "daily_free_credits": settings.default_daily_free_credits,
        "credits_per_rewarded_ad": settings.default_credits_per_rewarded_ad,
        "max_rewarded_ads_per_day": settings.default_max_rewarded_ads_per_day,
        "daily_budget_inr": settings.default_daily_budget_inr,
        "fallback_mode": False,
    }
    ts = now_iso()
    for key, val in defaults.items():
        conn.execute(
            "INSERT OR IGNORE INTO app_config (key, value_json, updated_at) VALUES (?, ?, ?)",
            (key, json.dumps(val), ts),
        )
    conn.commit()
