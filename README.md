# Kanha AI

A calm mental well-being and life guidance app built around the Bhagavad Gita. It supports English, Hindi, and Gujarati, keeps costs near zero for local dev, and stays strictly away from astrology or generic chatbot stuff.

Right now it's a working full-stack prototype: FastAPI backend, 701 indexed Gita verses with local `bge-m3` embeddings, a small admin page, and a Flutter mobile app.

## Screenshots

<p align="center">
  <img src="App_Screenshots/playstore/1.png" alt="Kanha AI Onboarding" width="260" />
  &nbsp;&nbsp;
  <img src="App_Screenshots/playstore/2.png" alt="Kanha AI Home and Daily Verse" width="260" />
</p>
<p align="center">
  <img src="App_Screenshots/playstore/3.png" alt="Explore the Bhagavad Gita" width="260" />
  &nbsp;&nbsp;
  <img src="App_Screenshots/playstore/4.png" alt="Calm Guidance from the Gita" width="260" />
</p>

## Project layout

```text
backend/   FastAPI API, auth, guardrails, RAG, credits, SQLite store, tests
data/      Raw sources, ingest script, embeddings script, canonical JSON files
admin/     Single-file HTML admin panel served at /admin
mobile/    Flutter app (Android, iOS, web, desktop)
design/    HTML design board for the Vraj UI palette and screens
```

## Concepts in short

**Gita dataset (`data/`)**
`ingest.py` merges raw sources (`gita/gita` for 701 Sanskrit shlokas, transliteration, English and Hindi; `JDhruv14/Bhagavad-Gita-QA` for 700 Gujarati explanations, plus an original `BG-13.35` Gujarati translation for 701/701/701 coverage; and curated `themes`/`life_situations` tags from `verses_sample.json` for 12 core verses) into `data/verses_full.json` and `data/chapters.json`. Passing `--load-db` upserts them into SQLite.

**Hybrid RAG + RRF (`backend/app/rag/retriever.py`)**
Instead of relying on one search method, `/ask` combines three:
1. Direct verse lookup if someone types something like `BG 2.47` or `ch 2:47`.
2. Semantic similarity using local `bge-m3` embeddings (`data/verse_embeddings.json`, 701 vectors) via Ollama, falling back to token cosine similarity when running in `mock` mode or if Ollama isn't running.
3. Keyword + theme overlap across EN/HI/GU, with a small Hinglish cue map (`chinta -> worry anxiety`, `gussa -> anger`, etc.) and stopword cleanup.

Vector and keyword rankings are merged with Reciprocal Rank Fusion (RRF, `k=60`). Zero-score verses are excluded so Chapter 1 doesn't get free rank points. When semantic vectors are active, meaning leads (`1.0`) and keywords act as a boost (`0.3`).

**LLM advisor & citation verification (`backend/app/ai/advisor.py`)**
Provider is swappable via `LLM_PROVIDER`: `mock`, `ollama`, `gemini`, or `openai`. The model only gets the retrieved verses and must return short JSON (`advice`, `one_step`, `verse_ids`, `topic_slug`). It is told not to repeat Sanskrit or full translations. After it responds, `verify_citations` checks every returned verse ID against what was actually retrieved, and the backend attaches the exact DB verse text. Fewer output tokens, no hallucinated shlokas.

**Guardrails (`backend/app/core/guardrails.py`)**
Runs before cache and before the LLM, at zero cost and zero credits:
- Crisis / self-harm checks run first (EN/HI/GU patterns) and return a supportive reply with India's Tele-MANAS helpline (`14416` / `1-800-891-4416`).
- Off-topic, jailbreak, code, hate speech, astrology, and tip-seeking questions get a plain BG-only refusal message.

**Query cache (`qa_cache`)**
Incoming questions are normalized and hashed with language and mode. Exact hits return right away without hitting the LLM or spending a credit.

**Daily INR budget circuit breaker (`daily_budget`)**
Every paid call adds its estimated INR cost to today's IST total. Once it hits `daily_budget_inr` (or if `fallback_mode` is toggled on in `/admin`), `/ask` switches to `retrieval_only`: it returns the closest Gita verses directly for free instead of burning money.

**Wisdom Credits & rewarded ads (`rewards.py`)**
Users get a small pool of free credits each day that resets at 12:00 AM IST. Asking a question deducts 1 credit atomically via the wallet and `credit_ledger`. If the AI call fails, that credit is refunded automatically. Running out returns `402 INSUFFICIENT_CREDITS`, and the user can watch a rewarded ad up to the daily cap. Real AdMob ECDSA SSV signature verification isn't wired up yet; local dev uses `dev-mock-complete`.

**Auth & privacy (`core/auth.py`, `api/v1/auth.py`)**
Accounts use first name, last name, email, and password (no age field). Passwords are hashed with PBKDF2-SHA256 (200k iterations + random salt). Sessions use HMAC-SHA256 signed `X-Device-Token` headers. Forgot-password stores only the SHA-256 hash of a 15-minute reset token (returned directly in the JSON response outside production until email is hooked up). Names and emails are never sent to the LLM or saved in cache.

**Database (`backend/app/db/`)**
Local dev uses SQLite (`kanhaai_dev.db`) with auto-seeding from `data/`. Tables cover verses, translations, topics, wallets, credit ledger, reward events, cache, usage logs, daily budget, feedback, app config, and notification logs. `docker-compose.yml` has Postgres (`pgvector`) + Redis ready for when this moves off SQLite.

**Admin panel (`admin/index.html`)**
Protected by `X-Admin-Key` (default dev key is `dev-admin-key`). Shows basic analytics (wallets, requests, cache hit rate, rewarded ads, estimated AI cost vs ad revenue), lets you tweak credits/budget/fallback live in `app_config`, and logs push broadcasts (FCM sending itself is still a stub).

**Mobile app (`mobile/`)**
Flutter app titled **Kanha AI** with a custom lotus/peacock-feather icon wired across Android (including adaptive icon), iOS, web, macOS, Windows, and Linux. UI follows a warm Vraj palette (`mobile/lib/theme/vraj_theme.dart`) and atomic folders under `mobile/lib/ui/` (`atoms`, `molecules`, `organisms`, `templates`). Includes onboarding with Sign Up / Log In / password recovery, EN/HI/GU language picker, home screen with daily verse and topics, advice screen with clickable verse citations, profile/account sheet, and a full 18-chapter Gita explorer with search and verse reader.

## Request flow for `POST /api/v1/ask`

1. Check `X-Device-Token` and make sure today's IST free credits are granted.
2. Run guardrails (crisis first, then policy refusal).
3. Check exact normalized cache.
4. Retrieve top 4 verses using Hybrid RAG + RRF.
5. Check daily INR budget / manual fallback mode; return verses only if triggered.
6. Deduct 1 Wisdom Credit atomically (return `402` if empty).
7. Call the configured LLM provider (refund the credit if it errors).
8. Verify citations, hydrate verse text from DB, log usage, cache the reply, return JSON.

## Running locally

### 1. Backend

```bash
cd backend
python -m venv .venv
source .venv/Scripts/activate   # PowerShell: .venv\Scripts\Activate.ps1
pip install -e ".[dev]"
pytest
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

- Swagger docs: `http://localhost:8000/docs`
- Admin panel: `http://localhost:8000/admin` (dev key: `dev-admin-key`)
- Health check: `http://localhost:8000/api/v1/health`

Copy `.env.example` to `backend/.env` if you want to override defaults. `app/config.py` loads `backend/.env` (and falls back to root `.env`) without needing `python-dotenv`.

By default `LLM_PROVIDER=mock`, so everything runs offline at zero cost. To use a local model with Ollama:

```env
LLM_PROVIDER=ollama
LLM_MODEL=<your-pulled-model>
LLM_BASE_URL=http://127.0.0.1:11434
EMBED_MODEL=bge-m3
```

For Gemini or OpenAI, set `LLM_PROVIDER=gemini` (or `openai`), `LLM_MODEL`, and `LLM_API_KEY`.

### 2. Rebuilding data or embeddings (optional)

`data/verses_full.json`, `data/chapters.json`, and `data/verse_embeddings.json` are already generated. If you change raw sources or want to regenerate vectors:

```bash
python data/ingest.py --load-db
python data/build_embeddings.py
```

(`build_embeddings.py` expects Ollama running locally with `bge-m3` pulled.)

### 3. Flutter app

Keep the backend running, then:

```bash
cd mobile
flutter pub get
flutter run
```

The Android emulator talks to `http://10.0.2.2:8000/api/v1` automatically. For a real phone on the same Wi-Fi, run uvicorn with `--host 0.0.0.0` and point `baseUrl` in `mobile/lib/services/api_client.dart` at your PC's LAN IP.

### 4. Docker (optional)

```bash
docker compose up --build
```

Spins up Postgres (`pgvector:pg16`), Redis 7, and the FastAPI backend.

## Main endpoints (`/api/v1`)

- **Public:** `GET /health`, `GET /metrics/public`, `GET /chapters`, `GET /verses`, `GET /verses/{chapter}/{verse}`, `GET /topics`, `GET /daily`, `POST /feedback`
- **Auth & profile:** `POST /auth/register`, `POST /auth/login`, `POST /auth/forgot-password`, `POST /auth/reset-password`, `POST /auth/change-password`, `POST /session/init`, `GET /profile`, `PUT /profile`, `GET /wallet`, `POST /notifications/token`
- **Guidance:** `POST /ask`
- **Rewards:** `POST /rewards/start`, `POST /rewards/ssv-callback`, `POST /rewards/dev-mock-complete`
- **Admin (`X-Admin-Key`):** `GET /admin/analytics`, `GET /admin/config`, `PUT /admin/config`, `POST /admin/notifications/send`

## Still prototype / to do

- Move storage and vector search from SQLite + JSON embeddings to Postgres + `pgvector` and Redis.
- Wire real AdMob SSV ECDSA verification instead of `dev-mock-complete`.
- Hook up email delivery for forgot-password reset tokens.
- Connect Firebase Admin SDK for live FCM notifications.
- Re-verify original author/translation licensing before any public/commercial release.

## Note

This app offers AI-assisted reflection based on the Bhagavad Gita. It is not astrology, therapy, medical advice, legal advice, or crisis counseling.
