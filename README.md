# Kanha AI: Your Gita Companion

Calm, practical **mental well-being & life guidance** inspired by Lord Krishna's counsel in the **Bhagavad Gita** — built for **India-only viability** with **Wisdom Credits**, **AdMob Rewarded Ads (SSV)**, **English / Hindi / Gujarati**, and **zero astrology**.

---

## Architecture (Prototype v1)

```text
Flutter Mobile App (Vraj/Vrindavan UI · Atomic Design)
   │  (Zero AI/DB keys on client)
   ▼
FastAPI Backend (backend/)
   ├─ 3-Tier Guardrails (Tele-MANAS Crisis Bypass · BG-Only Policy Refusal · Allow)
   ├─ Exact Normalized Cache (0 AI cost, 0 Wisdom Credits)
   ├─ INR Daily Budget Circuit Breaker (daily_budget_inr → retrieval_only fallback)
   ├─ Atomic Wisdom Credits Ledger + Idempotent Rewarded-Ad SSV
   ├─ Hybrid RAG (Direct Verse ID + Keyword + Cosine merged via RRF)
   ├─ Provider-Agnostic Advisor (mock | gemini | openai) — short ~60–110w JSON
   └─ DB-Side Citation Verifier & Verse Hydrator (0 output tokens for verse text!)
         │
         ▼
SQLite (local prototype)  ──►  Postgres + pgvector + Redis (docker-compose.yml / v1 prod)
```

## Key Features Implemented
- **Multilingual v1:** English (`en`), Hindi (`hi`), and Gujarati (`gu`) across UI, sample verses, topics, guardrails, and replies.
- **Simple Auth & Minimal Profile:** `first_name`, `last_name`, `email`, and `password` (no age requirement, no email verification in v1; includes forgot password, reset password, and change password). Names and emails are **never** sent to the LLM or stored in cache.
- **BG-Only Guardrails:**
  - *Crisis / self-harm* → compassionate response + **Tele-MANAS (`14416` / `1-800-891-4416`)**, ₹0.
  - *Controversial / malicious / astrology / off-topic* → *"This question is against policy. Kanha AI only offers calm life guidance rooted in the Bhagavad Gita."* (₹0, 0 credits spent).
- **Atomic Wisdom Credits & Rewarded Ads:** Midnight IST daily grants, conditional atomic deduction + refund on failure, idempotent reward session tracking (`mock` in dev; AdMob ECDSA SSV stub ready).
- **Admin Panel (`/admin`):** Analytics snapshot (wallets, questions, cache hit %, rewarded ads, ₹ AI cost vs. est. ad revenue), live config editor (`daily_free_credits`, `credits_per_rewarded_ad`, `max_rewarded_ads_per_day`, `daily_budget_inr`), and FCM push composer.
- **Atomic Design Flutter UI (`mobile/lib/ui/`):** Reusable `atoms/`, `molecules/`, `organisms/`, and `templates/` with a **Vraj / Vrindavan** palette.

## Project Layout

```text
kanhaai/
├── docker-compose.yml      # Postgres (pgvector) + Redis + FastAPI
├── .env.example            # Safe env template (copy to backend/.env)
├── admin/index.html        # Protected web Admin Panel (served at /admin)
├── data/                   # Prototype multilingual sample verses & topics (en/hi/gu)
├── backend/                # FastAPI + Hybrid RAG + Credits + Admin API + pytest
└── mobile/                 # Flutter prototype (Atomic Design + Vraj theme)
```

## Quick Start (Backend + Admin Panel — ₹0, No API Key Needed!)

```bash
cd backend
py -3.11 -m venv .venv
.venv\Scripts\activate      # macOS/Linux: source .venv/bin/activate
pip install -e ".[dev]"

# Run automated tests
pytest

# Start FastAPI (runs in mock LLM mode by default — ₹0 cost!)
uvicorn app.main:app --reload
```

- **API Docs (Swagger):** `http://localhost:8000/docs`
- **Admin Panel:** `http://localhost:8000/admin` (dev key: `dev-admin-key`)
- **Real AI key (optional):** Set `LLM_PROVIDER=gemini` (or `openai`) and `LLM_API_KEY=...` in your environment.

## Running the Flutter Mobile Prototype

1. Install **Flutter SDK** and **Android Studio** (or an Android emulator/device).
2. Inside `mobile/`:
   ```bash
   flutter create . --org com.kanhaai --project-name kanha_ai
   flutter pub get
   flutter run
   ```
   *(Android emulator connects to host FastAPI via `http://10.0.2.2:8000/api/v1` automatically.)*

## Docker (Postgres + pgvector + Redis)

```bash
docker compose up --build
```

## Roadmap
- **v1:** Full 700 verified open-licensed Gita verses (`en`/`hi`/`gu`), Postgres `pgvector` embeddings, live AdMob SSV + Firebase FCM V1.
- **v2:** **DeepEval** (*Ragas* alt.) offline RAG & tone evals, Hinglish rewriting, **Langfuse** LLMOps, GitHub Actions CI, **AWS (EC2 / Lambda)**.
- **v3:** **FastMCP** Gita server, **LangGraph** self-correcting `"Go Deeper"` mode, Colab **LoRA** tone benchmark, optional TTS.

## Notes
- Prototype verses in `data/verses_sample.json` are concise plain-language paraphrases for local testing; replace with verified open-licensed translations before production launch.
- This project offers AI-assisted philosophical reflection rooted in the Bhagavad Gita—**not** astrology, medical, legal, or crisis counseling.
