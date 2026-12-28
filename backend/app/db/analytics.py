import sqlite3
from typing import Callable

from app.config import settings
from app.db.schema import now_iso, today_ist


class AnalyticsMixin:
    _connect: Callable[[], sqlite3.Connection]
    _lock: object

    def today_spend_inr(self) -> float:
        with self._connect() as conn:
            row = conn.execute(
                "SELECT total_cost_inr FROM daily_budget WHERE date_ist=?", (today_ist(),)
            ).fetchone()
        return float(row["total_cost_inr"]) if row else 0.0

    def log_usage(
        self,
        request_id: str,
        wallet_id: str | None,
        status: str,
        lang: str,
        prompt_tokens: int = 0,
        completion_tokens: int = 0,
        cost_inr: float = 0.0,
        latency_ms: int = 0,
        topic_slug: str | None = None,
    ) -> None:
        with self._lock, self._connect() as conn:
            conn.execute(
                """
                INSERT INTO usage_logs
                (request_id, wallet_id, status, lang, prompt_tokens, completion_tokens, estimated_cost_inr, latency_ms, topic_slug, created_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (request_id, wallet_id, status, lang, prompt_tokens, completion_tokens, cost_inr, latency_ms, topic_slug, now_iso()),
            )
            if cost_inr > 0:
                conn.execute(
                    """
                    INSERT INTO daily_budget (date_ist, total_cost_inr, total_requests) VALUES (?, ?, 1)
                    ON CONFLICT(date_ist) DO UPDATE SET
                        total_cost_inr = total_cost_inr + excluded.total_cost_inr,
                        total_requests = total_requests + 1
                    """,
                    (today_ist(), cost_inr),
                )
            conn.commit()

    def add_feedback(self, request_id: str, rating: int, comment: str) -> None:
        with self._lock, self._connect() as conn:
            conn.execute(
                "INSERT INTO feedback (request_id, rating, comment, created_at) VALUES (?, ?, ?, ?)",
                (request_id, rating, comment, now_iso()),
            )
            conn.commit()

    def log_notification(self, title: str, body: str, target_filter: str) -> int:
        with self._lock, self._connect() as conn:
            count = conn.execute("SELECT COUNT(*) AS c FROM wallets WHERE push_token IS NOT NULL").fetchone()["c"]
            conn.execute(
                "INSERT INTO notifications_log (title, body, target_filter, sent_count, created_at) VALUES (?, ?, ?, ?, ?)",
                (title, body, target_filter, int(count), now_iso()),
            )
            conn.commit()
        return int(count)

    def get_analytics(self) -> dict:
        with self._connect() as conn:
            wallets = conn.execute("SELECT COUNT(*) AS c FROM wallets").fetchone()["c"]
            logs = conn.execute(
                "SELECT status, COUNT(*) AS c, SUM(estimated_cost_inr) AS cost FROM usage_logs GROUP BY status"
            ).fetchall()
            ads = conn.execute("SELECT COUNT(*) AS c FROM reward_events WHERE status='verified'").fetchone()["c"]
            top_topics = conn.execute(
                "SELECT topic_slug, COUNT(*) AS c FROM usage_logs WHERE topic_slug IS NOT NULL GROUP BY topic_slug ORDER BY c DESC LIMIT 5"
            ).fetchall()
            notifs = conn.execute(
                "SELECT title, body, target_filter, sent_count, created_at FROM notifications_log ORDER BY id DESC LIMIT 5"
            ).fetchall()
        by_status = {r["status"]: int(r["c"]) for r in logs}
        total_cost = round(sum(float(r["cost"] or 0.0) for r in logs), 4)
        total_reqs = sum(by_status.values())
        cache_hits = by_status.get("cached", 0)
        est_revenue = round(int(ads) * settings.estimated_revenue_per_ad_inr, 2)
        return {
            "total_wallets": int(wallets),
            "total_requests": total_reqs,
            "by_status": by_status,
            "cache_hit_pct": round((cache_hits / total_reqs) * 100, 1) if total_reqs else 0.0,
            "rewarded_ads_verified": int(ads),
            "total_cost_inr": total_cost,
            "estimated_ad_revenue_inr": est_revenue,
            "today_spend_inr": round(self.today_spend_inr(), 4),
            "top_topics": [{"slug": r["topic_slug"], "count": int(r["c"])} for r in top_topics],
            "recent_notifications": [dict(r) for r in notifs],
        }
