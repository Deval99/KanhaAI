import hashlib
import json
import re
import secrets
import sqlite3
import threading
from pathlib import Path

from app.config import settings
from app.db.analytics import AnalyticsMixin
from app.db.schema import now_iso, seed_database, today_ist


def normalize_query(text: str) -> str:
    return re.sub(r"\s+", " ", re.sub(r"[^\w\s\u0900-\u097F\u0A80-\u0AFF]", " ", text.lower())).strip()


def query_hash(normalized: str, lang: str, mode: str) -> str:
    return hashlib.sha256(f"{normalized}|{lang}|{mode}".encode("utf-8")).hexdigest()


class Store(AnalyticsMixin):
    def __init__(self, db_path: str | None = None) -> None:
        self.db_path = db_path or settings.database_path
        self._lock = threading.Lock()
        Path(self.db_path).parent.mkdir(parents=True, exist_ok=True)
        with self._connect() as conn:
            seed_database(conn)

    def _connect(self) -> sqlite3.Connection:
        conn = sqlite3.connect(self.db_path, timeout=15.0, check_same_thread=False)
        conn.row_factory = sqlite3.Row
        conn.execute("PRAGMA journal_mode=WAL")
        conn.execute("PRAGMA busy_timeout=5000")
        return conn

    def get_config(self) -> dict:
        with self._connect() as conn:
            rows = conn.execute("SELECT key, value_json FROM app_config").fetchall()
        return {r["key"]: json.loads(r["value_json"]) for r in rows}

    def update_config(self, updates: dict) -> dict:
        ts = now_iso()
        with self._lock, self._connect() as conn:
            for key, val in updates.items():
                conn.execute(
                    """
                    INSERT INTO app_config (key, value_json, updated_at) VALUES (?, ?, ?)
                    ON CONFLICT(key) DO UPDATE SET value_json=excluded.value_json, updated_at=excluded.updated_at
                    """,
                    (key, json.dumps(val), ts),
                )
            conn.commit()
        return self.get_config()

    def ensure_wallet(self, wallet_id: str) -> dict:
        today = today_ist()
        cfg = self.get_config()
        daily_free = int(cfg.get("daily_free_credits", 2))
        with self._lock, self._connect() as conn:
            row = conn.execute("SELECT * FROM wallets WHERE wallet_id=?", (wallet_id,)).fetchone()
            if not row:
                conn.execute(
                    "INSERT INTO wallets (wallet_id, balance, daily_free_granted_date, updated_at) VALUES (?, 0, NULL, ?)",
                    (wallet_id, now_iso()),
                )
                row = conn.execute("SELECT * FROM wallets WHERE wallet_id=?", (wallet_id,)).fetchone()

            if row["daily_free_granted_date"] != today and daily_free > 0:
                ref_id = f"daily:{wallet_id}:{today}"
                conn.execute(
                    "INSERT OR IGNORE INTO credit_ledger (wallet_id, delta, reason, ref_id, created_at) VALUES (?, ?, 'daily_grant', ?, ?)",
                    (wallet_id, daily_free, ref_id, now_iso()),
                )
                if conn.total_changes:
                    conn.execute(
                        "UPDATE wallets SET balance = balance + ?, daily_free_granted_date=?, updated_at=? WHERE wallet_id=?",
                        (daily_free, today, now_iso(), wallet_id),
                    )
                row = conn.execute("SELECT * FROM wallets WHERE wallet_id=?", (wallet_id,)).fetchone()
            conn.commit()
            return dict(row)

    def update_profile(self, wallet_id: str, first_name: str, last_name: str, age: int) -> dict:
        self.ensure_wallet(wallet_id)
        with self._lock, self._connect() as conn:
            conn.execute(
                "UPDATE wallets SET first_name=?, last_name=?, age=?, updated_at=? WHERE wallet_id=?",
                (first_name.strip(), last_name.strip(), age, now_iso(), wallet_id),
            )
            conn.commit()
            return dict(conn.execute("SELECT * FROM wallets WHERE wallet_id=?", (wallet_id,)).fetchone())

    def set_push_token(self, wallet_id: str, token: str) -> None:
        self.ensure_wallet(wallet_id)
        with self._lock, self._connect() as conn:
            conn.execute(
                "UPDATE wallets SET push_token=?, updated_at=? WHERE wallet_id=?",
                (token, now_iso(), wallet_id),
            )
            conn.commit()

    # Conditional UPDATE inside a lock prevents double-clicks from dropping balance below 0.
    def spend_credit(self, wallet_id: str, request_id: str) -> bool:
        with self._lock, self._connect() as conn:
            cur = conn.execute(
                "UPDATE wallets SET balance = balance - 1, updated_at=? WHERE wallet_id=? AND balance >= 1",
                (now_iso(), wallet_id),
            )
            if cur.rowcount == 0:
                conn.rollback()
                return False
            conn.execute(
                "INSERT INTO credit_ledger (wallet_id, delta, reason, ref_id, created_at) VALUES (?, -1, 'ask_spend', ?, ?)",
                (wallet_id, f"spend:{request_id}", now_iso()),
            )
            conn.commit()
            return True

    def refund_credit(self, wallet_id: str, request_id: str) -> None:
        ref_id = f"refund:{request_id}"
        with self._lock, self._connect() as conn:
            cur = conn.execute(
                "INSERT OR IGNORE INTO credit_ledger (wallet_id, delta, reason, ref_id, created_at) VALUES (?, 1, 'ask_refund', ?, ?)",
                (wallet_id, ref_id, now_iso()),
            )
            if cur.rowcount > 0:
                conn.execute(
                    "UPDATE wallets SET balance = balance + 1, updated_at=? WHERE wallet_id=?",
                    (now_iso(), wallet_id),
                )
            conn.commit()

    def ads_watched_today(self, wallet_id: str) -> int:
        prefix = f"{today_ist()}%"
        with self._connect() as conn:
            row = conn.execute(
                "SELECT COUNT(*) AS c FROM reward_events WHERE wallet_id=? AND status='verified' AND verified_at LIKE ?",
                (wallet_id, prefix),
            ).fetchone()
        return int(row["c"])

    def start_reward_session(self, wallet_id: str) -> tuple[str, int, int]:
        self.ensure_wallet(wallet_id)
        cfg = self.get_config()
        max_ads = int(cfg.get("max_rewarded_ads_per_day", 5))
        per_ad = int(cfg.get("credits_per_rewarded_ad", 1))
        watched = self.ads_watched_today(wallet_id)
        if watched >= max_ads:
            raise ValueError("Daily rewarded ad limit reached")
        session_id = f"rwd_{secrets.token_hex(8)}"
        with self._lock, self._connect() as conn:
            conn.execute(
                "INSERT INTO reward_events (reward_session_id, wallet_id, status, credits_granted, created_at) VALUES (?, ?, 'pending', ?, ?)",
                (session_id, wallet_id, per_ad, now_iso()),
            )
            conn.commit()
        return session_id, per_ad, max(0, max_ads - watched)

    def complete_reward(self, session_id: str, external_tx_id: str) -> tuple[bool, int, int]:
        with self._lock, self._connect() as conn:
            ev = conn.execute(
                "SELECT * FROM reward_events WHERE reward_session_id=?", (session_id,)
            ).fetchone()
            if not ev:
                raise LookupError("Unknown reward_session_id")
            if ev["status"] == "verified":
                bal = conn.execute("SELECT balance FROM wallets WHERE wallet_id=?", (ev["wallet_id"],)).fetchone()["balance"]
                return False, 0, int(bal)
            dup = conn.execute(
                "SELECT 1 FROM reward_events WHERE external_tx_id=?", (external_tx_id,)
            ).fetchone()
            if dup:
                bal = conn.execute("SELECT balance FROM wallets WHERE wallet_id=?", (ev["wallet_id"],)).fetchone()["balance"]
                return False, 0, int(bal)

            credits = int(ev["credits_granted"])
            conn.execute(
                "UPDATE reward_events SET status='verified', external_tx_id=?, verified_at=? WHERE reward_session_id=?",
                (external_tx_id, now_iso(), session_id),
            )
            conn.execute(
                "INSERT OR IGNORE INTO credit_ledger (wallet_id, delta, reason, ref_id, created_at) VALUES (?, ?, 'rewarded_ad', ?, ?)",
                (ev["wallet_id"], credits, f"ssv:{external_tx_id}", now_iso()),
            )
            conn.execute(
                "UPDATE wallets SET balance = balance + ?, updated_at=? WHERE wallet_id=?",
                (credits, now_iso(), ev["wallet_id"]),
            )
            bal = conn.execute("SELECT balance FROM wallets WHERE wallet_id=?", (ev["wallet_id"],)).fetchone()["balance"]
            conn.commit()
            return True, credits, int(bal)

    def get_verses(self) -> list[dict]:
        with self._connect() as conn:
            rows = conn.execute("SELECT * FROM verses ORDER BY chapter, verse").fetchall()
            tr_rows = conn.execute("SELECT * FROM verse_translations").fetchall()
        tr_map: dict[str, dict[str, str]] = {}
        src_map: dict[str, str] = {}
        for tr in tr_rows:
            tr_map.setdefault(tr["verse_id"], {})[tr["lang"]] = tr["translation"]
            src_map[tr["verse_id"]] = tr["source_name"]
        return [
            {
                "id": r["id"],
                "chapter": r["chapter"],
                "verse": r["verse"],
                "sanskrit": r["sanskrit"],
                "transliteration": r["transliteration"],
                "themes": json.loads(r["themes_json"]),
                "life_situations": json.loads(r["situations_json"]),
                "translations": tr_map.get(r["id"], {}),
                "source_name": src_map.get(r["id"], ""),
            }
            for r in rows
        ]

    def get_topics(self) -> list[dict]:
        with self._connect() as conn:
            rows = conn.execute("SELECT * FROM topics").fetchall()
        return [
            {
                "slug": r["slug"],
                "title": json.loads(r["title_json"]),
                "description": json.loads(r["description_json"]),
                "verse_ids": json.loads(r["verse_ids_json"]),
            }
            for r in rows
        ]

    def get_cached(self, q_hash: str) -> dict | None:
        with self._lock, self._connect() as conn:
            row = conn.execute("SELECT response_json FROM qa_cache WHERE query_hash=?", (q_hash,)).fetchone()
            if not row:
                return None
            conn.execute("UPDATE qa_cache SET hit_count = hit_count + 1 WHERE query_hash=?", (q_hash,))
            conn.commit()
            return json.loads(row["response_json"])

    def set_cached(self, q_hash: str, normalized: str, lang: str, mode: str, response: dict) -> None:
        with self._lock, self._connect() as conn:
            conn.execute(
                "INSERT OR REPLACE INTO qa_cache (query_hash, normalized_query, lang, mode, response_json, created_at) VALUES (?, ?, ?, ?, ?, ?)",
                (q_hash, normalized, lang, mode, json.dumps(response, ensure_ascii=False), now_iso()),
            )
            conn.commit()

store = Store()
