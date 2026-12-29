"""Generate local Ollama embeddings for all verses in data/verses_full.json.

Saves compact float vectors to data/verse_embeddings.json for Hybrid RAG in
backend/app/rag/retriever.py.
"""

from __future__ import annotations

import argparse
import json
import os
from pathlib import Path

import httpx

ROOT_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = ROOT_DIR / "data"
DEFAULT_INPUT = DATA_DIR / "verses_full.json"
DEFAULT_OUTPUT = DATA_DIR / "verse_embeddings.json"
DEFAULT_BASE_URL = os.getenv("LLM_BASE_URL", "http://127.0.0.1:11434").rstrip("/")
DEFAULT_MODEL = os.getenv("EMBED_MODEL", "bge-m3")


def build_verse_text(v: dict) -> str:
    translations = v.get("translations", {})
    parts = [
        translations.get("en", ""),
        translations.get("hi", ""),
        translations.get("gu", ""),
    ]
    themes = v.get("themes", [])
    situations = v.get("life_situations", [])
    if themes:
        parts.append("themes: " + ", ".join(themes))
    if situations:
        parts.append("situations: " + ", ".join(situations))
    return "\n".join(p for p in parts if p)


def main() -> None:
    parser = argparse.ArgumentParser(description="Build verse embeddings via local Ollama.")
    parser.add_argument("--input", type=Path, default=DEFAULT_INPUT)
    parser.add_argument("--output", type=Path, default=DEFAULT_OUTPUT)
    parser.add_argument("--base-url", default=DEFAULT_BASE_URL)
    parser.add_argument("--model", default=DEFAULT_MODEL)
    parser.add_argument("--batch-size", type=int, default=32)
    args = parser.parse_args()

    verses = json.loads(args.input.read_text(encoding="utf-8"))
    url = f"{args.base_url.rstrip('/')}/api/embed"
    embeddings: dict[str, list[float]] = {}

    with httpx.Client(timeout=180.0) as client:
        for start in range(0, len(verses), args.batch_size):
            batch = verses[start : start + args.batch_size]
            texts = [build_verse_text(v) for v in batch]
            resp = client.post(url, json={"model": args.model, "input": texts})
            resp.raise_for_status()
            vectors = resp.json()["embeddings"]
            if len(vectors) != len(batch):
                raise RuntimeError(f"Expected {len(batch)} embeddings, got {len(vectors)}")
            for verse, vec in zip(batch, vectors):
                embeddings[verse["id"]] = [round(float(x), 5) for x in vec]
            print(f"Embedded {min(start + args.batch_size, len(verses))}/{len(verses)} verses")

    payload = {"model": args.model, "embeddings": embeddings}
    args.output.write_text(json.dumps(payload, separators=(",", ":")), encoding="utf-8")
    size_mb = args.output.stat().st_size / (1024 * 1024)
    dims = len(next(iter(embeddings.values()))) if embeddings else 0
    print(f"Saved {len(embeddings)} embeddings ({dims}-dim, {size_mb:.2f} MB) to {args.output}")


if __name__ == "__main__":
    main()
