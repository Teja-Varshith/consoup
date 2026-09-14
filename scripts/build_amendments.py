"""Build the amendments dataset from the official text's own footnotes.

    python scripts/fetch.py && python scripts/build_amendments.py

The app shipped eleven amendments as a hardcoded tuple list, with a comment
admitting it was "a selection, not the set". There are a hundred and six.

**Why the footnotes and not a list of amendment acts.** The obvious source is
the hundred-odd separate amendment Acts, each stating what it changed. Reading
those means re-deriving the current wording ourselves and getting it wrong
somewhere. The consolidated text has already done that work, and records it in
a footnote hanging off every provision that was ever touched::

    1. Subs. by the Constitution (Seventh Amendment) Act, 1956, s. 2, for cl. (2)
       (w.e.f. 1-11-1956).
    3. Ins. by the Constitution (Thirty-fifth Amendment) Act, 1974, s. 2
       (w.e.f. 1-3-1975).

So the mapping from amendment to article is *already in the document*, stated
by the Ministry of Law and Justice, and this script inverts it. Nothing here is
typed out from memory: the amendment number, its year, what it did and the date
it took effect all come off the page.

**Attribution is positional.** A footnote belongs to the article whose text
carries its marker, so this walks each page, finds where each ``1[`` or ``2***``
marker sits, works out which article's span contains it, and reads that note.
Attributing every note on a page to every article on the page would smear the
42nd Amendment across provisions it never touched.
"""

from __future__ import annotations

import json
import re
import sys
from collections import defaultdict
from dataclasses import dataclass, field

from lib_source import (
    PROJECT_DIR,
    load_pages,
    split_footnotes,
    strip_page_furniture,
    unwrap,
)

OUTPUT_PATH = PROJECT_DIR / "assets" / "amendments.json"
ARTICLES_PATH = PROJECT_DIR / "assets" / "constitution.json"

BODY_FIRST_PAGE, BODY_LAST_PAGE = 32, 283

#: "the Constitution (Eighty-sixth Amendment) Act, 2002"
CITATION = re.compile(
    r"Constitution\s*\(\s*([A-Za-z \-]{3,60}?)\s*Amendment\s*\)\s*Act,?\s*(\d{4})",
    re.I,
)

#: "(w.e.f. 1-11-1956)" — when the change actually took effect.
EFFECTIVE = re.compile(r"w\.e\.f\.\s*(\d{1,2})-(\d{1,2})-(\d{4})")

#: A footnote marker in the body: "1[" opening amended wording, or "2***"
#: standing where words were removed.
MARKER = re.compile(r"(\d{1,2})\s*(?:\*?\[|\*\*\*)")

#: The start of one numbered footnote in the block beneath the rule.
NOTE_START = re.compile(r"^[ \t]*(\d{1,2})\.[ \t]*(?=\S)", re.M)

UNITS = {
    "first": 1, "second": 2, "third": 3, "fourth": 4, "fifth": 5, "sixth": 6,
    "seventh": 7, "eighth": 8, "ninth": 9, "tenth": 10, "eleventh": 11,
    "twelfth": 12, "thirteenth": 13, "fourteenth": 14, "fifteenth": 15,
    "sixteenth": 16, "seventeenth": 17, "eighteenth": 18, "nineteenth": 19,
}
TENS = {
    "twentieth": 20, "thirtieth": 30, "fortieth": 40, "fiftieth": 50,
    "sixtieth": 60, "seventieth": 70, "eightieth": 80, "ninetieth": 90,
    "twenty": 20, "thirty": 30, "forty": 40, "fifty": 50,
    "sixty": 60, "seventy": 70, "eighty": 80, "ninety": 90,
}

#: What a footnote says was done, in the order it is tested. "Omitted" is
#: checked before "substituted" because a note often reads "ins. by X ... and
#: omitted by Y", and the later fate is the one that matters.
ACTIONS = (
    ("omitted", re.compile(r"\b(omitted|rep\.|repealed)\b", re.I)),
    ("inserted", re.compile(r"\b(ins\.|inserted|added)\b", re.I)),
    ("substituted", re.compile(r"\b(subs\.|substituted)\b", re.I)),
)


def ordinal_to_int(text: str) -> int | None:
    """'Eighty-sixth' -> 86, 'One Hundred and First' -> 101."""
    total = 0
    for word in text.lower().replace("-", " ").split():
        if word in ("and", "one"):
            continue
        if word in ("hundred", "hundredth"):
            total += 100
        elif word in TENS:
            total += TENS[word]
        elif word in UNITS:
            total += UNITS[word]
        else:
            return None
    return total or None


@dataclass
class Change:
    article: str
    action: str

    def to_json(self) -> dict:
        return {"article": self.article, "action": self.action}


@dataclass
class Amendment:
    number: int
    year: int
    effective: str | None = None
    changes: list[Change] = field(default_factory=list)
    notes: list[str] = field(default_factory=list)

    @property
    def name(self) -> str:
        return f"The Constitution ({ordinal(self.number)} Amendment) Act, {self.year}"

    @property
    def articles(self) -> list[str]:
        seen = {c.article for c in self.changes}
        return sorted(seen, key=article_key)

    def summary(self) -> str:
        """A factual sentence built from what the footnotes actually say.

        Deliberately not a descriptive title — calling the 86th "Right to
        Education" is editorial, and nothing in the source says it. That
        phrasing can be authored later; this is what can be stated from the
        document alone.
        """
        grouped: dict[str, list[str]] = defaultdict(list)
        for change in self.changes:
            grouped[change.action].append(change.article)

        parts = []
        for action in ("inserted", "substituted", "omitted"):
            items = sorted(set(grouped.get(action, [])), key=article_key)
            if not items:
                continue
            shown = ", ".join(items[:6]) + (f" and {len(items) - 6} more" if len(items) > 6 else "")
            noun = "article" if len(items) == 1 else "articles"
            parts.append(f"{action.capitalize()} {noun} {shown}")
        return ". ".join(parts) + "." if parts else ""

    def to_json(self) -> dict:
        return {
            "number": self.number,
            "year": self.year,
            "name": self.name,
            "effective": self.effective,
            "summary": self.summary(),
            "articlesAffected": self.articles,
            "changes": [c.to_json() for c in self.changes],
        }


def ordinal(number: int) -> str:
    """106 -> 'One Hundred and Sixth', for the Act's formal name."""
    words = {v: k for k, v in UNITS.items()}
    tens_exact = {20: "Twentieth", 30: "Thirtieth", 40: "Fortieth", 50: "Fiftieth",
                  60: "Sixtieth", 70: "Seventieth", 80: "Eightieth", 90: "Ninetieth"}
    tens_prefix = {20: "Twenty", 30: "Thirty", 40: "Forty", 50: "Fifty",
                   60: "Sixty", 70: "Seventy", 80: "Eighty", 90: "Ninety"}

    def under_hundred(value: int) -> str:
        if value in words:
            return words[value].capitalize()
        if value in tens_exact:
            return tens_exact[value]
        return f"{tens_prefix[value // 10 * 10]}-{words[value % 10]}"

    if number < 100:
        return under_hundred(number)
    if number == 100:
        return "One Hundredth"
    return f"One Hundred and {under_hundred(number - 100)}"


def article_key(number: str) -> tuple[int, str]:
    match = re.match(r"^(\d+)([A-Z]*)$", number)
    return (int(match.group(1)), match.group(2)) if match else (10_000, number)


def page_spans(body: str, expected: list[str], cursor: int) -> list[tuple[int, str]]:
    """Where each article begins within one page's body, in order.

    ``cursor`` is the index into ``expected`` of the article already running
    when the page opened, so text before the first heading is attributed to the
    article it continues rather than to nothing.
    """
    spans: list[tuple[int, str]] = [(0, expected[cursor])] if cursor < len(expected) else []

    index = cursor
    while index + 1 < len(expected):
        nxt = expected[index + 1]
        digits, letters = re.match(r"^(\d+)([A-Z]*)$", nxt).groups()
        spelling = re.escape(digits) + "".join(r"[-‐-―]?" + ch for ch in letters)
        match = re.search(
            r"(?:^|\n)[ \t]*(?:\d{1,2}[ \t]*\*?\[?)?[ \t]*\[?[ \t]*" + spelling + r"[ \t]*\.[ \t]",
            body,
        )
        if not match:
            break
        spans.append((match.start(), nxt))
        index += 1

    return spans


def parse_notes(block: str) -> dict[int, str]:
    """The numbered footnotes printed beneath one page."""
    notes: dict[int, str] = {}
    starts = list(NOTE_START.finditer(block))
    for position, match in enumerate(starts):
        end = starts[position + 1].start() if position + 1 < len(starts) else len(block)
        notes[int(match.group(1))] = unwrap(block[match.end(): end])
    return notes


def citations_in(note: str, fallback: tuple[int, int] | None) -> list[tuple[int, int]]:
    """Every amendment a footnote names, as (number, year).

    A note may name two — "ins. by X ... and omitted by Y" — and both are real
    events in that article's history. A note reading "by s. 2 *ibid.*" names
    none and inherits the previous note's Act, which is what ``fallback`` is.
    """
    found = []
    for ordinal_words, year in CITATION.findall(note):
        number = ordinal_to_int(ordinal_words)
        if number:
            found.append((number, int(year)))

    if not found and fallback and re.search(r"\bibid\b", note, re.I):
        found.append(fallback)
    return found


def action_of(note: str) -> str:
    for name, pattern in ACTIONS:
        if pattern.search(note):
            return name
    return "amended"


def main() -> None:
    pages = load_pages()
    expected = [
        str(a["article"])
        for a in json.loads(ARTICLES_PATH.read_text(encoding="utf-8"))
        if str(a["article"]) != "0"
    ]

    amendments: dict[int, Amendment] = {}
    pairs: set[tuple[int, str, str]] = set()

    cursor = 0
    for index in range(BODY_FIRST_PAGE, BODY_LAST_PAGE):
        raw_body, raw_notes = split_footnotes(pages[index])
        body = strip_page_furniture(raw_body)
        notes = parse_notes(raw_notes)
        if not notes:
            # Still have to track where the reader is in the document.
            cursor += max(0, len(page_spans(body, expected, cursor)) - 1)
            continue

        spans = page_spans(body, expected, cursor)
        cursor += max(0, len(spans) - 1)

        previous: tuple[int, int] | None = None
        for marker in MARKER.finditer(body):
            note = notes.get(int(marker.group(1)))
            if not note:
                continue

            # The article whose span contains this marker.
            article = next(
                (name for start, name in reversed(spans) if start <= marker.start()),
                None,
            )
            if not article:
                continue

            found = citations_in(note, previous)
            if found:
                previous = found[-1]

            action = action_of(note)
            for number, year in found:
                amendment = amendments.setdefault(number, Amendment(number, year))
                # The earliest year seen is the Act's own; later mentions in a
                # combined note belong to the other Act named in it.
                amendment.year = min(amendment.year, year)

                effective = EFFECTIVE.search(note)
                if effective and not amendment.effective:
                    day, month, y = effective.groups()
                    amendment.effective = f"{y}-{int(month):02d}-{int(day):02d}"

                if (number, article, action) not in pairs:
                    pairs.add((number, article, action))
                    amendment.changes.append(Change(article=article, action=action))

    ordered = [amendments[n] for n in sorted(amendments)]

    print(f"amendments found : {len(ordered)}")
    print(f"  range          : {ordered[0].number} to {ordered[-1].number}")
    gaps = [n for n in range(1, ordered[-1].number + 1) if n not in amendments]
    print(f"  not cited       : {gaps}")
    print(f"  article links   : {sum(len(a.changes) for a in ordered)}")
    print()
    for probe in (1, 7, 42, 44, 73, 86, 101, 103, 106):
        found = amendments.get(probe)
        if not found:
            print(f"  {probe:4}  -- not cited --")
            continue
        print(f"  {probe:4} ({found.year}) {len(found.articles):3} articles: {found.summary()[:78]}")

    OUTPUT_PATH.write_text(
        json.dumps([a.to_json() for a in ordered], ensure_ascii=False, indent=1),
        encoding="utf-8",
    )
    print(f"\nwrote {OUTPUT_PATH} ({OUTPUT_PATH.stat().st_size:,} bytes)")


if __name__ == "__main__":
    main()
