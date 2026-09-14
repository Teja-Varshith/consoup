"""Integrity checks over the generated data.

    python scripts/validate.py

Run after any build script. Exits non-zero if anything fails, so it can gate a
release. Checks are deliberately blunt and specific: each one exists because
the thing it looks for has actually gone wrong at least once.
"""

from __future__ import annotations

import json
import re
import subprocess
import sys

from lib_source import PROJECT_DIR

ARTICLES_PATH = PROJECT_DIR / "assets" / "constitution.json"
PARTS_DART = PROJECT_DIR / "lib" / "articles" / "model" / "constitution_part.dart"

failures: list[str] = []
warnings: list[str] = []


def check(condition: bool, message: str) -> None:
    if not condition:
        failures.append(message)


def warn(condition: bool, message: str) -> None:
    if not condition:
        warnings.append(message)


def sort_key(number: str) -> tuple[int, str]:
    match = re.match(r"^(\d+)([A-Z]*)$", number)
    return (int(match.group(1)), match.group(2)) if match else (10_000, number)


def previous_articles() -> list[dict] | None:
    """The corpus as it was at HEAD, for a regression diff."""
    try:
        blob = subprocess.run(
            ["git", "show", "HEAD:assets/constitution.json"],
            cwd=PROJECT_DIR,
            capture_output=True,
            check=True,
        ).stdout.decode("utf-8")
        return json.loads(blob)
    except Exception:  # noqa: BLE001 - no git, or no such file at HEAD
        return None


def main() -> None:
    articles = json.loads(ARTICLES_PATH.read_text(encoding="utf-8"))
    numbers = [str(a["article"]) for a in articles]

    # --- shape -------------------------------------------------------------
    check(len(articles) > 440, f"only {len(articles)} articles parsed")
    duplicates = sorted({n for n in numbers if numbers.count(n) > 1})
    check(not duplicates, f"duplicate article numbers: {duplicates}")
    check(numbers == sorted(numbers, key=sort_key), "articles are not in document order")

    for key in ("article", "title", "description"):
        bad = [n for n, a in zip(numbers, articles) if key not in a]
        check(not bad, f"records missing {key!r}: {bad[:10]}")

    # --- the specific defects this rebuild existed to fix -------------------
    present = set(numbers)
    for required in ("320", "342A", "338B", "21A", "32A", "31D", "268A", "395"):
        check(required in present, f"article {required} is missing")

    # --- text quality ------------------------------------------------------
    # Footnote apparatus must not survive into anything a reader sees.
    for label, pattern in (
        ("footnote ref like '2['", r"\d\["),
        ("omitted-words stars", r"\*\*\*"),
        ("stray square bracket", r"[\[\]]"),
    ):
        bad = [
            a["article"] for a in articles
            if re.search(pattern, a["title"] + a["description"])
        ]
        check(not bad, f"{label} left in {len(bad)} records: {bad[:10]}")

    # The next article's heading number stranded on the end of this one's text,
    # e.g. Article 21 ending "...established by law. 21A." — the symptom of
    # slicing to the wrong edge of the following heading.
    #
    # Anchored on a *sentence end* followed by a bare number, so it does not
    # fire on the many articles that legitimately close with a cross-reference
    # ("...for the purposes of article 368."), where the number belongs to the
    # sentence rather than to the heading below it.
    bleed = [
        a["article"] for a in articles
        if re.search(r"[.;:]\s+\d{1,3}[A-Z]{0,3}\.\s*$", a["description"])
    ]
    check(not bleed, f"next article's number bled into {len(bleed)} records: {bleed[:10]}")

    empty = [a["article"] for a in articles if not a["description"].strip()]
    not_repealed = [
        a["article"] for a in articles
        if not a["description"].strip() and not a.get("repealed")
    ]
    check(
        not not_repealed,
        f"articles with no text that are not marked repealed: {not_repealed}",
    )
    warn(len(empty) < 12, f"{len(empty)} articles have no body text: {empty}")

    long_titles = [a["article"] for a in articles if len(a["title"]) > 200]
    check(not long_titles, f"titles over 200 chars (parse leak?): {long_titles}")

    untitled = [a["article"] for a in articles if len(a["title"].strip()) < 3]
    check(not untitled, f"articles with no real title: {untitled}")

    # --- the Parts index in Dart must still line up ------------------------
    if PARTS_DART.exists():
        dart = PARTS_DART.read_text(encoding="utf-8")
        firsts = re.findall(r"first:\s*'([0-9A-Z]+)'", dart)
        missing = [f for f in firsts if f not in present]
        check(not missing, f"Parts index names articles that do not exist: {missing}")

    # --- regression against the previous corpus ----------------------------
    before = previous_articles()
    if before is not None:
        old = {str(a["article"]).replace(" ", "") for a in before}
        lost = sorted(old - present, key=sort_key)
        check(not lost, f"articles present before and now gone: {lost}")

        old_by_num = {
            str(a["article"]).replace(" ", ""): a.get("description", "")
            for a in before
        }
        shrunk = [
            a["article"] for a in articles
            if a["article"] in old_by_num
            and old_by_num[a["article"]]
            and len(a["description"]) < len(old_by_num[a["article"]]) * 0.6
            and not a.get("repealed")
        ]
        warn(
            len(shrunk) < 15,
            f"{len(shrunk)} articles lost >40% of their text: {shrunk[:12]}",
        )
        print(f"regression base : {len(before)} articles at HEAD")
        print(f"  added         : {len(present - old)}")
        print(f"  removed       : {len(old - present)}")

    # --- report ------------------------------------------------------------
    print(f"\narticles        : {len(articles)}")
    print(f"  repealed      : {sum(1 for a in articles if a.get('repealed'))}")
    print(f"  empty text    : {len(empty)}")
    median = sorted(len(a["description"]) for a in articles)[len(articles) // 2]
    print(f"  median length : {median} chars")

    for message in warnings:
        print(f"WARN  {message}")
    for message in failures:
        print(f"FAIL  {message}")

    if failures:
        sys.exit(f"\n{len(failures)} check(s) failed")
    print(f"\nAll checks passed ({len(warnings)} warning(s)).")


if __name__ == "__main__":
    main()
