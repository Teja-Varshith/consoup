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
SCHEDULES_PATH = PROJECT_DIR / "assets" / "schedules.json"
AMENDMENTS_PATH = PROJECT_DIR / "assets" / "amendments.json"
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


#: Counts that are matters of fact rather than of parsing, so a drift in any of
#: them means the extraction broke rather than that the Constitution changed.
#: Keyed by schedule number: (section heading contains, expected entry count).
KNOWN_COUNTS = [
    (1, "THE STATES", 28),          # 28 States
    (1, "UNION TERRITORIES", 8),    # 8 Union territories
    (3, "", 8),                     # 8 forms of oath or affirmation
    (7, "List I", 100),             # Union List, including lettered entries
    (7, "List II", 61),             # State List
    (7, "List III", 52),            # Concurrent List
    (8, "", 22),                    # 22 scheduled languages
]


def check_schedules(article_numbers: set[str]) -> None:
    if not SCHEDULES_PATH.exists():
        warnings.append("schedules.json not built yet")
        return

    schedules = json.loads(SCHEDULES_PATH.read_text(encoding="utf-8"))
    by_number = {s["number"]: s for s in schedules}

    check(len(schedules) == 12, f"expected 12 schedules, found {len(schedules)}")
    check(
        sorted(by_number) == list(range(1, 13)),
        f"schedules are not numbered 1-12: {sorted(by_number)}",
    )

    for schedule in schedules:
        label = schedule.get("name", schedule["number"])

        check(bool(schedule.get("title")), f"{label} has no title")
        check(bool(schedule.get("sections")), f"{label} has no sections")
        check(
            any(s["entries"] for s in schedule.get("sections", [])),
            f"{label} has no entries at all",
        )

        # Every cross-reference must land on a real article, or the link the
        # reader taps goes nowhere.
        dangling = [a for a in schedule.get("articles", []) if a not in article_numbers]
        check(not dangling, f"{label} references missing articles: {dangling}")
        check(bool(schedule.get("articles")), f"{label} has no article reference")

        text = " ".join(
            entry for section in schedule.get("sections", [])
            for entry in section["entries"]
        )
        for name, pattern in (("footnote ref", r"\d\["), ("stray bracket", r"[\[\]]")):
            check(
                not re.search(pattern, text),
                f"{label} still contains a {name}",
            )

    for number, heading, expected in KNOWN_COUNTS:
        schedule = by_number.get(number)
        if not schedule:
            continue
        # Anchored with a word boundary, because "List I" is a prefix of both
        # "List II" and "List III" — a plain substring test sums all three.
        matching = [
            s for s in schedule["sections"]
            if not heading
            or re.search(rf"\b{re.escape(heading)}\b", s["heading"], re.I)
        ]
        actual = sum(len(s["entries"]) for s in matching)
        check(
            actual == expected,
            f"{schedule['name']} {heading or '(all)'}: expected {expected} "
            f"entries, found {actual}",
        )

    print(f"schedules       : {len(schedules)}")
    print(f"  entries       : {sum(len(s['entries']) for sc in schedules for s in sc['sections'])}")


#: What each amendment is actually known for, as (number, article, action).
#: Every one is a fact any constitutional law textbook states, so a miss means
#: the extraction drifted rather than that history changed. Each of these caught
#: a real bug: the abbreviated verbs ("Ins.", "Subs.") never matching, one
#: footnote's two Acts sharing a single verb, and a note printed without a full
#: stop after its number swallowing the one below it.
KNOWN_CHANGES = [
    (1, "31A", "inserted"),     # saving of laws acquiring estates
    (42, "51A", "inserted"),    # Fundamental Duties
    (86, "21A", "inserted"),    # right to education
    (86, "45", "substituted"),
    (101, "246A", "inserted"),  # GST
    (103, "15", "inserted"),    # EWS reservation
    (106, "330A", "inserted"),  # women's reservation
]


def check_amendments(article_numbers: set[str]) -> None:
    if not AMENDMENTS_PATH.exists():
        warnings.append("amendments.json not built yet")
        return

    amendments = json.loads(AMENDMENTS_PATH.read_text(encoding="utf-8"))
    by_number = {a["number"]: a for a in amendments}

    check(len(amendments) >= 70, f"only {len(amendments)} amendments extracted")
    check(
        [a["number"] for a in amendments] == list(range(1, 108)),
        "amendments are not exactly 1 to 107",
    )

    for amendment in amendments:
        label = f"Amendment {amendment['number']}"
        check(
            1950 <= amendment["year"] <= 2026,
            f"{label} has an implausible year: {amendment['year']}",
        )
        dangling = [
            a for a in amendment.get("articlesAffected", []) if a not in article_numbers
        ]
        check(not dangling, f"{label} references missing articles: {dangling}")
        check(bool(amendment.get("summary")), f"{label} has an empty summary")

    for number, article, action in KNOWN_CHANGES:
        amendment = by_number.get(number)
        if not amendment:
            failures.append(f"Amendment {number} was not extracted at all")
            continue
        matched = any(
            c["article"] == article and c["action"] == action
            for c in amendment["changes"]
        )
        check(
            matched,
            f"Amendment {number} should show {article} {action}; "
            f"got {[c for c in amendment['changes'] if c['article'] == article] or 'nothing'}",
        )

    links = sum(len(a["changes"]) for a in amendments)
    print(f"amendments      : {len(amendments)} ({links} article links)")


#: Openers `gen_plain_words.tidy` strips. If one reaches the corpus, either the
#: stripping missed a variant or someone pasted a rendering in by hand.
PREAMBLE = re.compile(
    r"^\s*(?:in\s+(?:simple|plain)\s+(?:terms|words|english)\b"
    r"|(?:this|the)\s+article\s+(?:says|states|means|provides)\b"
    r"|plain\s+english\s*[:,-]"
    r"|here(?:'s| is)\b)",
    re.I,
)


def check_plain_words(articles: list[dict]) -> None:
    """Sanity checks on the generated plain-language renderings.

    Silent while none exist, so the pipeline can be run in stages. What it looks
    for is a rendering that has stopped being one: an unstripped preamble, a
    rewording longer than the text it rewords (rule 6 of the prompt, and a sign
    the model started explaining rather than rewording), or one attached to a
    repealed article that has no text to reword.
    """
    with_plain = [a for a in articles if a.get("simplified")]
    if not with_plain:
        warnings.append("no plain-language renderings yet (run gen_plain_words.py)")
        return

    leaked = [a["article"] for a in with_plain if PREAMBLE.match(a["simplified"])]
    check(not leaked, f"plain words still carry a preamble: {leaked[:10]}")

    quoted = [
        a["article"] for a in with_plain
        if a["simplified"].startswith(('"', "“"))
    ]
    check(not quoted, f"plain words wrapped in quotes: {quoted[:10]}")

    # A little slack over the original is fine — spelling out a term of art
    # costs words — but half again as long means it is no longer a rewording.
    bloated = [
        a["article"] for a in with_plain
        if len(a["simplified"]) > max(400, len(a["description"]) * 1.5)
    ]
    check(not bloated, f"plain words longer than the article: {bloated[:10]}")

    stubs = [a["article"] for a in with_plain if len(a["simplified"]) < 25]
    check(not stubs, f"plain words too short to say anything: {stubs[:10]}")

    on_repealed = [
        a["article"] for a in with_plain
        if a.get("repealed") and not a["description"].strip()
    ]
    check(
        not on_repealed,
        f"plain words on repealed articles with no text: {on_repealed[:10]}",
    )

    missing = [
        a["article"] for a in articles
        if a["description"].strip() and not a.get("repealed") and not a.get("simplified")
    ]
    warn(not missing, f"{len(missing)} articles still have no plain words")
    print(f"plain words     : {len(with_plain)} of {len(articles)} articles")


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

    # A struck-down amendment is still printed; apply_updates.py says so.
    unnoted = [n for n, a in zip(numbers, articles)
               if "National Judicial Appointments" in a["title"] + a["description"] and not a.get("note")]
    check(not unnoted, f"articles naming the struck-down Commission without a note: {unnoted}")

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

    check_schedules(present)
    check_amendments(present)
    check_plain_words(articles)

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
