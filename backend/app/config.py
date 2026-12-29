import os
from dataclasses import dataclass
from pathlib import Path

ROOT_DIR = Path(__file__).resolve().parents[2]
BACKEND_DIR = Path(__file__).resolve().parents[1]


def _load_dotenv(path: Path) -> None:
    """Minimal zero-dependency .env loader (does not overwrite explicit env vars)."""
    if not path.exists():
        return
    for raw_line in path.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        key = key.strip()
        value = value.strip().strip('"').strip("'")
        if key:
            os.environ.setdefault(key, value)


_load_dotenv(BACKEND_DIR / ".env")
_load_dotenv(ROOT_DIR / ".env")


@dataclass(frozen=True)
class Settings:
    env: str = os.getenv("ENV", "development")
    database_path: str = os.getenv("DATABASE_PATH", str(ROOT_DIR / "kanhaai_dev.db"))
    data_dir: Path = ROOT_DIR / "data"
    admin_dir: Path = ROOT_DIR / "admin"

    llm_provider: str = os.getenv("LLM_PROVIDER", "mock")
    llm_model: str = os.getenv("LLM_MODEL", "gemini-2.5-flash-lite")
    llm_api_key: str = os.getenv("LLM_API_KEY", "")
    llm_base_url: str = os.getenv("LLM_BASE_URL", "http://127.0.0.1:11434").rstrip("/")
    llm_timeout_seconds: float = float(os.getenv("LLM_TIMEOUT_SECONDS", "90.0"))
    embed_model: str = os.getenv("EMBED_MODEL", "bge-m3")

    device_token_secret: str = os.getenv(
        "DEVICE_TOKEN_SECRET", "dev-only-secret-change-in-production"
    )
    admin_api_key: str = os.getenv("ADMIN_API_KEY", "dev-admin-key")
    cors_origins: tuple[str, ...] = tuple(
        o.strip()
        for o in os.getenv(
            "CORS_ORIGINS",
            "http://localhost:3000,http://localhost:8000,http://127.0.0.1:8000",
        ).split(",")
        if o.strip()
    )

    default_daily_free_credits: int = int(os.getenv("DEFAULT_DAILY_FREE_CREDITS", "2"))
    default_credits_per_rewarded_ad: int = int(
        os.getenv("DEFAULT_CREDITS_PER_REWARDED_AD", "1")
    )
    default_max_rewarded_ads_per_day: int = int(
        os.getenv("DEFAULT_MAX_REWARDED_ADS_PER_DAY", "5")
    )
    default_daily_budget_inr: float = float(os.getenv("DEFAULT_DAILY_BUDGET_INR", "50.0"))
    estimated_cost_per_call_inr: float = float(
        os.getenv("ESTIMATED_COST_PER_CALL_INR", "0.06")
    )
    estimated_revenue_per_ad_inr: float = float(
        os.getenv("ESTIMATED_REVENUE_PER_AD_INR", "0.16")
    )

    @property
    def is_production(self) -> bool:
        return self.env.lower() == "production"


settings = Settings()
