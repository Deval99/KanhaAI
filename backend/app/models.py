import re
from typing import Literal

from pydantic import BaseModel, Field, field_validator

Lang = Literal["en", "hi", "gu"]
AskMode = Literal["standard", "deep"]

_EMAIL_RE = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")


def _normalize_email(value: str) -> str:
    cleaned = value.strip().lower()
    if not _EMAIL_RE.match(cleaned) or len(cleaned) > 254:
        raise ValueError("Please enter a valid email address.")
    return cleaned


class ProfileUpdate(BaseModel):
    first_name: str = Field(min_length=1, max_length=50)
    last_name: str = Field(min_length=1, max_length=50)
    email: str | None = Field(default=None, max_length=254)

    @field_validator("email")
    @classmethod
    def validate_email(cls, v: str | None) -> str | None:
        return None if v is None else _normalize_email(v)


class RegisterRequest(BaseModel):
    first_name: str = Field(min_length=1, max_length=50)
    last_name: str = Field(min_length=1, max_length=50)
    email: str = Field(min_length=3, max_length=254)
    password: str = Field(min_length=6, max_length=128)

    @field_validator("email")
    @classmethod
    def validate_email(cls, v: str) -> str:
        return _normalize_email(v)


class LoginRequest(BaseModel):
    email: str = Field(min_length=3, max_length=254)
    password: str = Field(min_length=1, max_length=128)

    @field_validator("email")
    @classmethod
    def validate_email(cls, v: str) -> str:
        return _normalize_email(v)


class ForgotPasswordRequest(BaseModel):
    email: str = Field(min_length=3, max_length=254)

    @field_validator("email")
    @classmethod
    def validate_email(cls, v: str) -> str:
        return _normalize_email(v)


class ResetPasswordRequest(BaseModel):
    email: str = Field(min_length=3, max_length=254)
    reset_token: str = Field(min_length=6, max_length=256)
    new_password: str = Field(min_length=6, max_length=128)

    @field_validator("email")
    @classmethod
    def validate_email(cls, v: str) -> str:
        return _normalize_email(v)


class ChangePasswordRequest(BaseModel):
    current_password: str = Field(min_length=1, max_length=128)
    new_password: str = Field(min_length=6, max_length=128)


class AuthResponse(BaseModel):
    device_token: str
    wallet_id: str
    first_name: str
    last_name: str
    email: str
    balance: int


class PushTokenRequest(BaseModel):
    token: str = Field(min_length=10, max_length=512)


class AskRequest(BaseModel):
    question: str = Field(min_length=2, max_length=500)
    lang: Lang = "en"
    mode: AskMode = "standard"


class HydratedVerse(BaseModel):
    id: str
    chapter: int
    verse: int
    sanskrit: str
    transliteration: str
    translation: str
    source_name: str
    themes: list[str]


class AskResponse(BaseModel):
    status: Literal["ok", "cached", "retrieval_only", "policy_refusal", "crisis_support"]
    advice: str = ""
    one_step: str = ""
    verses: list[HydratedVerse] = Field(default_factory=list)
    topic_slug: str | None = None
    message: str = ""
    helpline: dict[str, str] | None = None
    credits_remaining: int = 0
    credits_spent: int = 0
    request_id: str


class RewardStartResponse(BaseModel):
    reward_session_id: str
    credits_to_grant: int
    ads_remaining_today: int


class RewardCompleteRequest(BaseModel):
    reward_session_id: str = Field(min_length=4, max_length=128)
    external_tx_id: str | None = Field(default=None, max_length=128)


class FeedbackRequest(BaseModel):
    request_id: str = Field(min_length=4, max_length=128)
    rating: Literal[-1, 1]
    comment: str = Field(default="", max_length=400)


class AdminConfigUpdate(BaseModel):
    daily_free_credits: int = Field(ge=0, le=50)
    credits_per_rewarded_ad: int = Field(ge=1, le=20)
    max_rewarded_ads_per_day: int = Field(ge=0, le=50)
    daily_budget_inr: float = Field(ge=0.0, le=100000.0)
    fallback_mode: bool = False


class AdminNotificationRequest(BaseModel):
    title: str = Field(min_length=2, max_length=80)
    body: str = Field(min_length=2, max_length=240)
    target_filter: str = Field(default="all", max_length=32)


class AdvisorOutput(BaseModel):
    advice: str
    one_step: str
    verse_ids: list[str]
    topic_slug: str | None = None
