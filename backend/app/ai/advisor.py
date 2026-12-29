import json
import re

import httpx

from app.config import settings
from app.models import AdvisorOutput, AskMode, Lang

_SYSTEM_PROMPT = (
    "You are Kanha AI, offering calm, compassionate text guidance inspired by Lord Krishna's "
    "counsel in the Bhagavad Gita ('I am always here to help'). "
    "Rules: ONLY use the provided verses. Never invent quotes or verse numbers. "
    "NO astrology, kundali, planetary claims, future predictions, or medical diagnoses. "
    "Never repeat the Sanskrit shloka or full verse translation (the backend attaches them). "
    "Respond ONLY as valid JSON with keys: advice (2-4 short sentences, warm & steady), "
    "one_step (1 crisp action/mindset shift), verse_ids (1-2 exact IDs from context), "
    "topic_slug (optional short slug or null)."
)

_LANG_NAMES = {"en": "English", "hi": "Hindi (Devanagari)", "gu": "Gujarati"}

_MOCK_COPY = {
    "en": (
        "Take a slow breath, friend. What feels heavy right now is a passing wave, not the end of your path. "
        "Anchor yourself in one sincere step you can take today, and leave anxious control over outcomes aside.",
        "Write down one small task inside your control today, complete it calmly, and let the rest wait.",
    ),
    "hi": (
        "एक गहरी साँस लो, मित्र। जो आज भारी लग रहा है, वह एक गुज़रता हुआ दौर है, तुम्हारे रास्ते का अंत नहीं। "
        "परिणाम की चिंता छोड़कर आज के एक सच्चे कदम पर ध्यान दो—मैं हमेशा तुम्हारे साथ हूँ।",
        "आज जो एक छोटा काम तुम्हारे नियंत्रण में है, उसे लिखकर शांत मन से पूरा करो।",
    ),
    "gu": (
        "એક ઊંડો શ્વાસ લો, મિત્ર. આજે જે ભારે લાગી રહ્યું છે તે પસાર થતો સમય છે, તમારા માર્ગનો અંત નથી. "
        "પરિણામની ચિંતા છોડીને આજના એક સાચા પગલા પર ધ્યાન આપો—હું હંમેશા તમારી સાથે છું.",
        "આજે તમારા નિયંત્રણમાં હોય તેવું એક નાનું કામ લખીને શાંત મનથી પૂર્ણ કરો.",
    ),
}


def _mock_generate(retrieved: list[dict], lang: Lang) -> tuple[AdvisorOutput, int, int]:
    advice, one_step = _MOCK_COPY[lang]
    chosen = [v["id"] for v in retrieved[:1]]
    return (
        AdvisorOutput(advice=advice, one_step=one_step, verse_ids=chosen, topic_slug="overthinking"),
        180,
        75,
    )


def _extract_json(text: str) -> dict:
    cleaned = re.sub(r"<think>.*?</think>", "", text, flags=re.DOTALL).strip()
    cleaned = re.sub(r"^```(?:json)?\s*|\s*```$", "", cleaned).strip()
    return json.loads(cleaned)


async def generate_advice(
    question: str,
    retrieved: list[dict],
    lang: Lang,
    mode: AskMode,
) -> tuple[AdvisorOutput, int, int]:
    provider = settings.llm_provider.lower()
    if provider == "mock" or (provider in {"gemini", "openai"} and not settings.llm_api_key):
        return _mock_generate(retrieved, lang)

    max_tokens = 420 if mode == "deep" else 260
    context = "\n".join(
        f"[{v['id']}] {v['translations'].get('en', '')}" for v in retrieved
    )
    user_prompt = (
        f"Reply in: {_LANG_NAMES[lang]}\n"
        f"Retrieved verses:\n{context}\n\n"
        f"User question:\n\"\"\"{question}\"\"\""
    )

    if provider == "ollama":
        url = f"{settings.llm_base_url}/api/chat"
        payload = {
            "model": settings.llm_model,
            "stream": False,
            "think": False,
            "format": "json",
            "options": {"num_predict": max_tokens, "temperature": 0.4},
            "messages": [
                {"role": "system", "content": _SYSTEM_PROMPT},
                {"role": "user", "content": user_prompt},
            ],
        }
        async with httpx.AsyncClient(timeout=settings.llm_timeout_seconds) as client:
            res = await client.post(url, json=payload)
            res.raise_for_status()
            data = res.json()
        raw_text = data.get("message", {}).get("content", "")
        parsed = AdvisorOutput(**_extract_json(raw_text))
        return parsed, int(data.get("prompt_eval_count", 0)), int(data.get("eval_count", 0))

    if provider == "gemini":
        url = (
            f"https://generativelanguage.googleapis.com/v1beta/models/"
            f"{settings.llm_model}:generateContent?key={settings.llm_api_key}"
        )
        payload = {
            "system_instruction": {"parts": [{"text": _SYSTEM_PROMPT}]},
            "contents": [{"parts": [{"text": user_prompt}]}],
            "generationConfig": {
                "maxOutputTokens": max_tokens,
                "responseMimeType": "application/json",
            },
        }
        async with httpx.AsyncClient(timeout=20.0) as client:
            res = await client.post(url, json=payload)
            res.raise_for_status()
            data = res.json()
        raw_text = data["candidates"][0]["content"]["parts"][0]["text"]
        usage = data.get("usageMetadata", {})
        parsed = AdvisorOutput(**_extract_json(raw_text))
        return parsed, int(usage.get("promptTokenCount", 0)), int(usage.get("candidatesTokenCount", 0))

    if provider == "openai":
        payload = {
            "model": settings.llm_model,
            "max_tokens": max_tokens,
            "response_format": {"type": "json_object"},
            "messages": [
                {"role": "system", "content": _SYSTEM_PROMPT},
                {"role": "user", "content": user_prompt},
            ],
        }
        headers = {"Authorization": f"Bearer {settings.llm_api_key}"}
        async with httpx.AsyncClient(timeout=20.0) as client:
            res = await client.post("https://api.openai.com/v1/chat/completions", json=payload, headers=headers)
            res.raise_for_status()
            data = res.json()
        raw_text = data["choices"][0]["message"]["content"]
        usage = data.get("usage", {})
        parsed = AdvisorOutput(**_extract_json(raw_text))
        return parsed, int(usage.get("prompt_tokens", 0)), int(usage.get("completion_tokens", 0))

    return _mock_generate(retrieved, lang)


def verify_citations(output: AdvisorOutput, retrieved: list[dict]) -> list[str]:
    allowed = {v["id"] for v in retrieved}
    valid = [vid for vid in output.verse_ids if vid in allowed]
    if not valid and retrieved:
        return [retrieved[0]["id"]]
    return valid[:2]
