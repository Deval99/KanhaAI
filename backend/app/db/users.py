import hmac
import sqlite3
from datetime import datetime, timezone
from typing import Callable

from app.db.schema import now_iso


class UsersMixin:
    _connect: Callable[[], sqlite3.Connection]
    _lock: object
    ensure_wallet: Callable[[str], dict]

    def get_wallet_by_email(self, email: str) -> dict | None:
        normalized = email.strip().lower()
        with self._connect() as conn:
            row = conn.execute(
                "SELECT * FROM wallets WHERE lower(email)=?", (normalized,)
            ).fetchone()
        return dict(row) if row else None

    def create_email_account(
        self,
        wallet_id: str,
        first_name: str,
        last_name: str,
        email: str,
        password_hash: str,
    ) -> dict:
        normalized = email.strip().lower()
        with self._lock, self._connect() as conn:
            existing = conn.execute(
                "SELECT 1 FROM wallets WHERE lower(email)=?", (normalized,)
            ).fetchone()
            if existing:
                raise ValueError("An account with this email already exists.")
            conn.execute(
                """
                INSERT INTO wallets (wallet_id, auth_type, first_name, last_name, email, password_hash, balance, daily_free_granted_date, updated_at)
                VALUES (?, 'email', ?, ?, ?, ?, 0, NULL, ?)
                """,
                (wallet_id, first_name.strip(), last_name.strip(), normalized, password_hash, now_iso()),
            )
            conn.commit()
        return self.ensure_wallet(wallet_id)

    def update_profile(
        self,
        wallet_id: str,
        first_name: str,
        last_name: str,
        email: str | None = None,
    ) -> dict:
        self.ensure_wallet(wallet_id)
        with self._lock, self._connect() as conn:
            if email is not None:
                normalized = email.strip().lower()
                dup = conn.execute(
                    "SELECT 1 FROM wallets WHERE lower(email)=? AND wallet_id != ?",
                    (normalized, wallet_id),
                ).fetchone()
                if dup:
                    raise ValueError("This email is already used by another account.")
                conn.execute(
                    "UPDATE wallets SET first_name=?, last_name=?, email=?, updated_at=? WHERE wallet_id=?",
                    (first_name.strip(), last_name.strip(), normalized, now_iso(), wallet_id),
                )
            else:
                conn.execute(
                    "UPDATE wallets SET first_name=?, last_name=?, updated_at=? WHERE wallet_id=?",
                    (first_name.strip(), last_name.strip(), now_iso(), wallet_id),
                )
            conn.commit()
            return dict(conn.execute("SELECT * FROM wallets WHERE wallet_id=?", (wallet_id,)).fetchone())

    def set_reset_token(self, wallet_id: str, token_hash: str, expires_at: str) -> None:
        with self._lock, self._connect() as conn:
            conn.execute(
                "UPDATE wallets SET reset_token_hash=?, reset_token_expires_at=?, updated_at=? WHERE wallet_id=?",
                (token_hash, expires_at, now_iso(), wallet_id),
            )
            conn.commit()

    def reset_password_with_token(self, email: str, token_hash: str, new_password_hash: str) -> bool:
        normalized = email.strip().lower()
        now = datetime.now(timezone.utc)
        with self._lock, self._connect() as conn:
            row = conn.execute(
                "SELECT wallet_id, reset_token_hash, reset_token_expires_at FROM wallets WHERE lower(email)=?",
                (normalized,),
            ).fetchone()
            if not row or not row["reset_token_hash"] or not row["reset_token_expires_at"]:
                return False
            try:
                expires = datetime.fromisoformat(row["reset_token_expires_at"])
            except ValueError:
                return False
            if expires.tzinfo is None:
                expires = expires.replace(tzinfo=timezone.utc)
            if now > expires or not hmac.compare_digest(row["reset_token_hash"], token_hash):
                return False
            conn.execute(
                """
                UPDATE wallets
                SET password_hash=?, reset_token_hash=NULL, reset_token_expires_at=NULL, updated_at=?
                WHERE wallet_id=?
                """,
                (new_password_hash, now_iso(), row["wallet_id"]),
            )
            conn.commit()
            return True

    def update_password(self, wallet_id: str, new_password_hash: str) -> None:
        with self._lock, self._connect() as conn:
            conn.execute(
                """
                UPDATE wallets
                SET password_hash=?, reset_token_hash=NULL, reset_token_expires_at=NULL, updated_at=?
                WHERE wallet_id=?
                """,
                (new_password_hash, now_iso(), wallet_id),
            )
            conn.commit()
