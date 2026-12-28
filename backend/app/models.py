from typing import Literal

from pydantic import BaseModel, Field

Lang = Literal["en", "hi", "gu"]
AskMode = Literal["standard", "deep"]


class ProfileUpdate(BaseModel):
    first_name: str = Field(min_length=1, max_length=50)
    last_name: str = Field(min_length=1, max_length=50)
    age: int = Field(ge=1, le=120)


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
