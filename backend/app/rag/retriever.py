import json
import math
import re
from collections import Counter
from pathlib import Path

import httpx

from app.config import settings

_VERSE_REF_RE = re.compile(r"(?:bg|chapter|ch)?\s*(\d{1,2})\s*[:.\-]\s*(\d{1,3})", re.IGNORECASE)
_TOKEN_RE = re.compile(r"[a-zA-Z0-9\u0900-\u097F\u0A80-\u0AFF]+")
_STOPWORDS = {
    # Pronouns & determiners
    "me", "my", "myself", "we", "our", "ours", "ourselves", "you", "your",
    "yours", "yourself", "yourselves", "he", "him", "his", "himself", "she",
    "her", "hers", "herself", "it", "its", "itself", "they", "them", "their",
    "theirs", "themselves", "this", "that", "these", "those", "some", "any",
    "each", "few", "more", "most", "other", "such", "all", "both", "one",
    # Articles, prepositions & conjunctions
    "an", "the", "and", "but", "if", "or", "because", "as", "until", "while",
    "of", "at", "by", "for", "with", "about", "against", "between", "into",
    "through", "during", "before", "after", "above", "below", "to", "from",
    "up", "down", "in", "out", "on", "off", "over", "under", "again",
    "further", "then", "once", "here", "there", "than", "too", "very", "also",
    "just", "only", "own", "same", "so", "now", "nor", "not", "no",
    # Auxiliaries, modals & question words
    "am", "is", "are", "was", "were", "be", "been", "being", "have", "has",
    "had", "having", "do", "does", "did", "doing", "will", "would", "shall",
    "should", "can", "could", "may", "might", "must", "ought", "get", "got",
    "what", "which", "who", "whom", "whose", "where", "when", "why", "how",
    "tell", "please", "feel", "like", "really", "much", "many", "ever",
    # Common Hinglish filler words
    "kya", "kyu", "kyun", "kaise", "hai", "hain", "tha", "thi", "ho",
    "hota", "hoti", "raha", "rahi", "rahe", "ka", "ki", "ke", "ko", "se",
    "mein", "par", "pe", "aur", "bhi", "toh", "hi", "ya", "nahi",
    "na", "kar", "karo", "karna", "karni", "karne", "mujhe", "mera", "meri",
    "mere", "hum", "hume", "aap", "tum", "main", "ye", "yeh", "wo", "woh",
    "bahut", "thoda", "kuch", "koi", "sab", "ek", "guide", "explain",
    # Common Hindi (Devanagari) filler words
    "है", "हैं", "था", "थी", "थे", "का", "की", "के", "को", "से", "में", "पर",
    "और", "भी", "तो", "ही", "या", "नहीं", "ना", "रहा", "रही", "रहे", "हो",
    "होता", "होती", "हुआ", "हुई", "मुझे", "मेरा", "मेरी", "मेरे", "मैं", "हम",
    "आप", "तुम", "यह", "वह", "ये", "वे", "बहुत", "कुछ", "कोई", "क्या", "कैसे",
    "क्यों", "कर", "करो", "करना", "करने", "जो", "जब", "तब", "इस", "उस",
    # Common Gujarati filler words
    "છે", "છું", "છો", "થાય", "ને", "નો", "ની", "નું", "ના", "માં", "પર",
    "અને", "પણ", "તો", "કે", "આ", "તે", "એ", "હું", "મને", "મારો", "મારી",
    "મારા", "ખૂબ", "બહુ", "થોડું", "કંઈ", "કોઈ", "નથી", "શું", "કેમ", "કેવી",
    "રીતે", "કરો", "કરવું", "કરવા", "જે", "જ્યારે", "ત્યારે", "રહ્યો", "રહી",
}

# Lightweight Hinglish cues mapped to English concepts for keyword retrieval.
_HINGLISH_HINTS = {
    "tension": "anxiety stress",
    "chinta": "worry anxiety",
    "chintaa": "worry anxiety",
    "pareeksha": "exam",
    "pariksha": "exam",
    "haar": "failure defeat",
    "thak": "burnout tired",
    "gussa": "anger",
    "krodh": "anger",
    "dukhi": "grief sadness",
    "dukh": "grief sadness",
    "akela": "loneliness",
    "dar": "fear",
    "bharosa": "trust",
    "shanti": "calm peace",
    "mann": "mind overthinking",
    "man": "mind overthinking",
}

_EMBEDDINGS_CACHE: dict[str, list[float]] | None = None
_EMBEDDINGS_MODEL: str | None = None
_EMBEDDINGS_MTIME: float | None = None


def _load_verse_embeddings() -> tuple[dict[str, list[float]], str | None]:
    global _EMBEDDINGS_CACHE, _EMBEDDINGS_MODEL, _EMBEDDINGS_MTIME
    path = Path(settings.data_dir) / "verse_embeddings.json"
    if not path.exists():
        return {}, None
    mtime = path.stat().st_mtime
    if _EMBEDDINGS_CACHE is not None and _EMBEDDINGS_MTIME == mtime:
        return _EMBEDDINGS_CACHE, _EMBEDDINGS_MODEL
    data = json.loads(path.read_text(encoding="utf-8"))
    if isinstance(data, dict) and "embeddings" in data:
        _EMBEDDINGS_CACHE = data["embeddings"]
        _EMBEDDINGS_MODEL = data.get("model", settings.embed_model)
    else:
        _EMBEDDINGS_CACHE = data
        _EMBEDDINGS_MODEL = settings.embed_model
    _EMBEDDINGS_MTIME = mtime
    return _EMBEDDINGS_CACHE, _EMBEDDINGS_MODEL


def _embed_query(query: str, model: str) -> list[float] | None:
    if settings.llm_provider.lower() == "mock":
        return None
    url = f"{settings.llm_base_url}/api/embed"
    try:
        resp = httpx.post(url, json={"model": model, "input": query}, timeout=15.0)
        resp.raise_for_status()
        embeddings = resp.json().get("embeddings")
        if embeddings and isinstance(embeddings[0], list):
            return embeddings[0]
    except Exception:
        return None
    return None


def _tokenize(text: str) -> list[str]:
    raw = [t.lower() for t in _TOKEN_RE.findall(text)]
    expanded: list[str] = []
    for tok in raw:
        if len(tok) < 2 or tok in _STOPWORDS:
            continue
        expanded.append(tok)
        if tok in _HINGLISH_HINTS:
            expanded.extend(_HINGLISH_HINTS[tok].split())
    return expanded


def _cosine(a: Counter[str], b: Counter[str]) -> float:
    if not a or not b:
        return 0.0
    common = set(a) & set(b)
    if not common:
        return 0.0
    dot = sum(a[k] * b[k] for k in common)
    mag_a = math.sqrt(sum(v * v for v in a.values()))
    mag_b = math.sqrt(sum(v * v for v in b.values()))
    return dot / (mag_a * mag_b) if mag_a and mag_b else 0.0


def _vec_cosine(a: list[float], b: list[float]) -> float:
    if not a or not b or len(a) != len(b):
        return 0.0
    dot = sum(x * y for x, y in zip(a, b))
    mag_a = math.sqrt(sum(x * x for x in a))
    mag_b = math.sqrt(sum(y * y for y in b))
    return dot / (mag_a * mag_b) if mag_a and mag_b else 0.0


def retrieve_hybrid(query: str, verses: list[dict], top_k: int = 4) -> list[dict]:
    if not verses:
        return []

    by_id = {v["id"]: v for v in verses}
    direct_ids: list[str] = []
    for ch, vs in _VERSE_REF_RE.findall(query):
        vid = f"BG-{int(ch)}.{int(vs)}"
        if vid in by_id and vid not in direct_ids:
            direct_ids.append(vid)

    q_tokens = _tokenize(query)
    q_counter = Counter(q_tokens)
    q_set = set(q_tokens)

    verse_vecs, embed_model = _load_verse_embeddings()
    q_vec = _embed_query(query, embed_model or settings.embed_model) if verse_vecs else None

    vec_scores: list[tuple[str, float]] = []
    kw_scores: list[tuple[str, float]] = []
    for v in verses:
        vid = v["id"]
        doc = " ".join([
            v["translations"].get("en", ""),
            v["translations"].get("hi", ""),
            v["translations"].get("gu", ""),
            " ".join(v["themes"]),
            " ".join(v["life_situations"]),
        ])
        d_tokens = _tokenize(doc)

        if q_vec is not None and vid in verse_vecs:
            vec_scores.append((vid, _vec_cosine(q_vec, verse_vecs[vid])))
        else:
            d_counter = Counter(d_tokens)
            vec_scores.append((vid, _cosine(q_counter, d_counter)))

        overlap = len(q_set & set(d_tokens))
        theme_hit = sum(1.5 for t in v["themes"] if any(w in q_set for w in _tokenize(t)))
        kw_scores.append((vid, overlap + theme_hit))

    # Reciprocal Rank Fusion merges positive vector & keyword rankings so zero-score
    # verses (e.g. Chapter 1 in input order) never receive free rank points.
    # When semantic embeddings are active, let meaning lead and keywords boost/tie-break.
    vec_positive = [(vid, s) for vid, s in vec_scores if s > 0]
    kw_positive = [(vid, s) for vid, s in kw_scores if s > 0]
    vec_rank = {vid: r for r, (vid, _) in enumerate(sorted(vec_positive, key=lambda x: -x[1]), 1)}
    kw_rank = {vid: r for r, (vid, _) in enumerate(sorted(kw_positive, key=lambda x: -x[1]), 1)}
    vec_weight = 1.0
    kw_weight = 0.3 if q_vec is not None else 1.0
    k_rrf = 60.0
    fused = {
        vid: (
            (vec_weight / (k_rrf + vec_rank[vid]) if vid in vec_rank else 0.0)
            + (kw_weight / (k_rrf + kw_rank[vid]) if vid in kw_rank else 0.0)
        )
        for vid in by_id
    }

    ordered_ids = direct_ids + [
        vid for vid, _ in sorted(fused.items(), key=lambda x: -x[1]) if vid not in direct_ids
    ]
    return [by_id[vid] for vid in ordered_ids[:top_k]]
