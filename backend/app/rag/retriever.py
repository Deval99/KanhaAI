import math
import re
from collections import Counter

_VERSE_REF_RE = re.compile(r"(?:bg|chapter|ch)?\s*(\d{1,2})\s*[:.\-]\s*(\d{1,3})", re.IGNORECASE)
_TOKEN_RE = re.compile(r"[a-zA-Z0-9\u0900-\u097F\u0A80-\u0AFF]+")
_STOPWORDS = {
    "the", "and", "for", "with", "that", "this", "have", "from", "what",
    "about", "feel", "like", "just", "very", "you", "your", "are", "was",
    "but", "not", "all", "can", "how", "why", "who", "will", "into",
}

# Lightweight Hinglish cues mapped to English concepts for prototype retrieval.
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

    vec_scores: list[tuple[str, float]] = []
    kw_scores: list[tuple[str, float]] = []
    for v in verses:
        doc = " ".join([
            v["translations"].get("en", ""),
            v["translations"].get("hi", ""),
            v["translations"].get("gu", ""),
            " ".join(v["themes"]),
            " ".join(v["life_situations"]),
        ])
        d_tokens = _tokenize(doc)
        d_counter = Counter(d_tokens)
        vec_scores.append((v["id"], _cosine(q_counter, d_counter)))

        overlap = len(q_set & set(d_tokens))
        theme_hit = sum(1.5 for t in v["themes"] if any(w in q_set for w in _tokenize(t)))
        kw_scores.append((v["id"], overlap + theme_hit))

    # Reciprocal Rank Fusion merges vector & keyword rankings without score-scale tuning.
    vec_rank = {vid: r for r, (vid, _) in enumerate(sorted(vec_scores, key=lambda x: -x[1]), 1)}
    kw_rank = {vid: r for r, (vid, _) in enumerate(sorted(kw_scores, key=lambda x: -x[1]), 1)}
    k_rrf = 60.0
    fused = {
        vid: (1.0 / (k_rrf + vec_rank[vid])) + (1.0 / (k_rrf + kw_rank[vid]))
        for vid in by_id
    }

    ordered_ids = direct_ids + [
        vid for vid, _ in sorted(fused.items(), key=lambda x: -x[1]) if vid not in direct_ids
    ]
    return [by_id[vid] for vid in ordered_ids[:top_k]]
