"""Deterministic offline ingestion pipeline for Kanha AI's hybrid Gita dataset.

Merges:
  1. gita/gita (Unlicense repo) — 701 Sanskrit shlokas, IAST, English (Swami Sivananda),
     and Hindi (Swami Ramsukhdas).
  2. JDhruv14/Bhagavad-Gita-QA (MIT) — Gujarati verse-aligned explanations (700 verses).
  3. data/verses_sample.json — preserves curated themes and life_situations for the
     12 core verses so existing topics and keyword retrieval stay strong.

Outputs a DB-agnostic canonical file: data/verses_full.json
Pass --load-db to upsert into the SQLite database (kanhaai_dev.db by default).
"""

from __future__ import annotations

import argparse
import csv
import json
import re
import sqlite3
from collections import defaultdict
from pathlib import Path

ROOT_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = ROOT_DIR / "data"
RAW_GITA_DIR = DATA_DIR / "raw" / "gita_gita"
RAW_GU_CSV = DATA_DIR / "raw" / "bhagavad_gita_qa_gu" / "gujarati.csv"
SAMPLE_PATH = DATA_DIR / "verses_sample.json"
OUTPUT_PATH = DATA_DIR / "verses_full.json"
CHAPTERS_OUTPUT_PATH = DATA_DIR / "chapters.json"
DEFAULT_DB_PATH = ROOT_DIR / "kanhaai_dev.db"

EN_AUTHOR_ID = 16  # Swami Sivananda (701/701)
HI_AUTHOR_ID = 1   # Swami Ramsukhdas (701/701)

EN_SOURCE = {
    "source_name": "gita/gita — Swami Sivananda",
    "license": "Unlicense (repo); verify original author rights before commercial launch",
}
HI_SOURCE = {
    "source_name": "gita/gita — Swami Ramsukhdas",
    "license": "Unlicense (repo); verify original author rights before commercial launch",
}
GU_QA_SOURCE = {
    "source_name": "JDhruv14/Bhagavad-Gita-QA (Gujarati explanation excerpt)",
    "license": "MIT",
}
GU_MANUAL_FALLBACKS = {
    "BG-13.35": (
        "આ રીતે જે લોકો જ્ઞાનરૂપી નેત્રથી ક્ષેત્ર અને ક્ષેત્રજ્ઞ વચ્ચેનો ભેદ તથા ભૂત-પ્રકૃતિમાંથી મુક્તિને જાણે છે, તેઓ પરમ તત્વ (પરમાત્મા) ને પ્રાપ્ત કરે છે."
    ),
}
GU_MANUAL_SOURCE = {
    "source_name": "Original Gujarati translation added for completeness (BG-13.35)",
    "license": "Project-Translation",
}

_GU_SUMMARY_HINTS = (
    "શું કહે",
    "અર્થ",
    "સાર",
    "સમજાવ",
    "વર્ણવ",
    "સંદેશ",
    "ઉપદેશ",
    "મુખ્ય",
)

_LEADING_VERSE_MARKER = re.compile(r"^[।॥\s]*\d+\.\d+(?:\s*[-–—]+\s*\d+\.\d+)?[।॥\s]*")
_TRAILING_VERSE_MARKER = re.compile(r"[।॥\s]*\d+\.\d+(?:\s*[-–—]+\s*\d+\.\d+)?[।॥\s]*$")
_INLINE_FOOTNOTE = re.compile(r"\s*\([^)]*टिप्पणी[^)]*\)")


def _clean_text(text: str) -> str:
    cleaned = text.replace("\xa0", " ").replace("\r\n", "\n")
    cleaned = re.sub(r"[ \t]+", " ", cleaned)
    cleaned = re.sub(r"\n{2,}", "\n", cleaned)
    return cleaned.strip()


def _clean_translation(text: str) -> str:
    cleaned = _clean_text(text)
    cleaned = _LEADING_VERSE_MARKER.sub("", cleaned)
    cleaned = _TRAILING_VERSE_MARKER.sub("", cleaned)
    cleaned = _INLINE_FOOTNOTE.sub("", cleaned)
    cleaned = re.sub(r"[ \t]+", " ", cleaned)
    return cleaned.strip()


def _pick_best_gujarati_answer(qa_rows: list[tuple[str, str]]) -> str:
    for question, answer in qa_rows:
        if any(hint in question for hint in _GU_SUMMARY_HINTS) and answer:
            return _clean_text(answer)
    for _, answer in qa_rows:
        if answer:
            return _clean_text(answer)
    return ""


def build_merged_verses() -> list[dict]:
    verses_raw = json.loads((RAW_GITA_DIR / "verse.json").read_text(encoding="utf-8"))
    trans_raw = json.loads((RAW_GITA_DIR / "translation.json").read_text(encoding="utf-8"))

    by_verse_author: dict[tuple[int, int], str] = {}
    for row in trans_raw:
        key = (int(row["verse_id"]), int(row["author_id"]))
        by_verse_author[key] = _clean_translation(row.get("description", ""))

    gu_by_ch_v: dict[tuple[int, int], list[tuple[str, str]]] = defaultdict(list)
    with RAW_GU_CSV.open(encoding="utf-8-sig", newline="") as f:
        for row in csv.DictReader(f):
            ch = int(row["chapter_no"])
            vnum = int(row["verse_no"])
            gu_by_ch_v[(ch, vnum)].append(
                (row.get("question", "").strip(), row.get("answer", "").strip())
            )

    sample_by_id: dict[str, dict] = {}
    if SAMPLE_PATH.exists():
        for sv in json.loads(SAMPLE_PATH.read_text(encoding="utf-8")):
            sample_by_id[sv["id"]] = sv

    merged: list[dict] = []
    verses_sorted = sorted(verses_raw, key=lambda r: (int(r["chapter_number"]), int(r["verse_number"])))

    for raw in verses_sorted:
        ch = int(raw["chapter_number"])
        vnum = int(raw["verse_number"])
        vid = f"BG-{ch}.{vnum}"
        raw_id = int(raw["id"])
        sample = sample_by_id.get(vid)

        en_text = by_verse_author.get((raw_id, EN_AUTHOR_ID), "")
        hi_text = by_verse_author.get((raw_id, HI_AUTHOR_ID), "")

        translations: dict[str, str] = {}
        sources: dict[str, dict[str, str]] = {}

        if en_text:
            translations["en"] = en_text
            sources["en"] = EN_SOURCE
        if hi_text:
            translations["hi"] = hi_text
            sources["hi"] = HI_SOURCE

        gu_text = _pick_best_gujarati_answer(gu_by_ch_v.get((ch, vnum), []))
        if gu_text:
            translations["gu"] = gu_text
            sources["gu"] = GU_QA_SOURCE
        elif vid in GU_MANUAL_FALLBACKS:
            translations["gu"] = GU_MANUAL_FALLBACKS[vid]
            sources["gu"] = GU_MANUAL_SOURCE

        merged.append(
            {
                "id": vid,
                "chapter": ch,
                "verse": vnum,
                "sanskrit": _clean_text(raw.get("text", "")),
                "transliteration": _clean_text(raw.get("transliteration", "")),
                "themes": sample.get("themes", []) if sample else [],
                "life_situations": sample.get("life_situations", []) if sample else [],
                "translations": translations,
                "sources": sources,
                "source_name": EN_SOURCE["source_name"],
                "license": EN_SOURCE["license"],
            }
        )

    return merged


def build_chapters() -> list[dict]:
    chapters_path = RAW_GITA_DIR / "chapters.json"
    if not chapters_path.exists():
        return []
    raw_chapters = json.loads(chapters_path.read_text(encoding="utf-8"))
    chapters: list[dict] = []
    for c in sorted(raw_chapters, key=lambda r: int(r["chapter_number"])):
        chapters.append(
            {
                "chapter_number": int(c["chapter_number"]),
                "name": _clean_text(c.get("name", "")),
                "name_transliterated": _clean_text(c.get("name_transliterated", "")),
                "name_meaning": _clean_text(c.get("name_meaning", "")),
                "verses_count": int(c.get("verses_count", 0)),
                "summary": {
                    "en": _clean_text(c.get("chapter_summary", "")),
                    "hi": _clean_text(c.get("chapter_summary_hindi", "")),
                },
            }
        )
    return chapters


def upsert_into_sqlite(verses: list[dict], db_path: Path) -> None:
    conn = sqlite3.connect(str(db_path))
    try:
        conn.execute("PRAGMA journal_mode=WAL")
        for v in verses:
            conn.execute(
                """
                INSERT INTO verses (id, chapter, verse, sanskrit, transliteration, themes_json, situations_json)
                VALUES (?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT(id) DO UPDATE SET
                    chapter = excluded.chapter,
                    verse = excluded.verse,
                    sanskrit = excluded.sanskrit,
                    transliteration = excluded.transliteration,
                    themes_json = excluded.themes_json,
                    situations_json = excluded.situations_json
                """,
                (
                    v["id"],
                    v["chapter"],
                    v["verse"],
                    v["sanskrit"],
                    v["transliteration"],
                    json.dumps(v["themes"], ensure_ascii=False),
                    json.dumps(v["life_situations"], ensure_ascii=False),
                ),
            )
            for lang, text in v["translations"].items():
                src = v.get("sources", {}).get(lang, {})
                source_name = src.get("source_name", v.get("source_name", ""))
                license_name = src.get("license", v.get("license", ""))
                conn.execute(
                    """
                    INSERT INTO verse_translations (verse_id, lang, translation, source_name, license)
                    VALUES (?, ?, ?, ?, ?)
                    ON CONFLICT(verse_id, lang) DO UPDATE SET
                        translation = excluded.translation,
                        source_name = excluded.source_name,
                        license = excluded.license
                    """,
                    (v["id"], lang, text, source_name, license_name),
                )
        conn.commit()
    finally:
        conn.close()


def main() -> None:
    parser = argparse.ArgumentParser(description="Merge hybrid Bhagavad Gita datasets into canonical JSON.")
    parser.add_argument("--output", type=Path, default=OUTPUT_PATH, help="Output JSON path.")
    parser.add_argument("--load-db", action="store_true", help="Upsert merged verses into SQLite.")
    parser.add_argument("--db-path", type=Path, default=DEFAULT_DB_PATH, help="SQLite DB path.")
    args = parser.parse_args()

    verses = build_merged_verses()
    args.output.write_text(json.dumps(verses, ensure_ascii=False, indent=2), encoding="utf-8")

    chapters = build_chapters()
    if chapters:
        CHAPTERS_OUTPUT_PATH.write_text(json.dumps(chapters, ensure_ascii=False, indent=2), encoding="utf-8")
        print(f"Wrote {len(chapters)} chapters to {CHAPTERS_OUTPUT_PATH}")

    en_count = sum(1 for v in verses if "en" in v["translations"])
    hi_count = sum(1 for v in verses if "hi" in v["translations"])
    gu_count = sum(1 for v in verses if "gu" in v["translations"])
    print(f"Wrote {len(verses)} verses to {args.output}")
    print(f"Translations — EN: {en_count}, HI: {hi_count}, GU: {gu_count}")

    if args.load_db:
        upsert_into_sqlite(verses, args.db_path)
        print(f"Upserted {len(verses)} verses into {args.db_path}")


if __name__ == "__main__":
    main()
