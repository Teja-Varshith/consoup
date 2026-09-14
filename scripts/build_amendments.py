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

from build_articles import article_spans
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
#:
#: The full stop after the number is optional because the typesetting is not
#: consistent about it — Article 21A's insertion is recorded under a note
#: printed "2 Ins. by the Constitution (Eighty-sixth Amendment) Act, 2002".
#: Requiring the stop merged that note into the one above it, so the 86th
#: Amendment lost Article 21A, which is the whole of what it is known for.
#:
#: A capital letter is required after the number to compensate: every note opens
#: with one ("Subs.", "Ins.", "The", "Original", "Added"), while a wrapped
#: continuation line beginning with a digit does not.
NOTE_START = re.compile(r"^[ \t]*(\d{1,2})[.)]?[ \t]+(?=[A-Z(\"])", re.M)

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
#: Note the abbreviations carry no trailing ``\b``. A word boundary needs a word
#: character on one side, and "ins." is followed by a space — so ``\bins\.\b``
#: never matches anything at all. Since "Subs." and "Ins." are the two commonest
#: verbs in the whole document, that one character silently downgraded most
#: changes to the catch-all "amended".
ACTIONS = (
    ("omitted", re.compile(r"\bomitted\b|\brep\.|\brepealed\b", re.I)),
    ("inserted", re.compile(r"\bins\.|\binserted\b|\badded\b", re.I)),
    ("substituted", re.compile(r"\bsubs\.|\bsubstituted\b", re.I)),
)


def _value(word: str) -> int | None:
    if word in ("hundred", "hundredth"):
        return 100
    return TENS.get(word) or UNITS.get(word)


def ordinal_to_int(text: str) -> int | None:
    """'Eighty-sixth' -> 86, 'One Hundred and First' -> 101.

    Also reads 'seventythird'. The footnotes are justified text, so a citation
    can break at the hyphen — "the Constitution (Seventy-\\nthird Amendment)
    Act" — and rejoining the line removes the hyphen along with the break. Rather
    than teach the shared de-hyphenator which compounds to keep, an unrecognised
    word is split at every point and accepted if both halves are ordinals. This
    was quietly costing whole amendments, not just their names.
    """
    total = 0
    for word in text.lower().replace("-", " ").split():
        if word in ("and", "one"):
            continue

        value = _value(word)
        if value is None:
            value = next(
                (
                    left + right
                    for index in range(3, len(word) - 2)
                    if (left := _value(word[:index])) is not None
                    and (right := _value(word[index:])) is not None
                ),
                None,
            )
        if value is None:
            return None
        total += value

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
        for action in ("inserted", "substituted", "omitted", "amended"):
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


def stitch(pages: list[str], start: int, stop: int) -> tuple[str, list[int]]:
    """The body text of a page range, plus where each page starts within it.

    Built exactly the way `lib_source.body_text` builds it — same cleaning, same
    "\\n" join — so that character positions here mean the same thing as they do
    to `article_spans`. The offsets are what turn a marker's position on a page
    into a position in the whole document, and so into an article.
    """
    chunks: list[str] = []
    offsets: list[int] = []
    total = 0

    for page in pages[start:stop]:
        body = strip_page_furniture(split_footnotes(page)[0])
        offsets.append(total)
        chunks.append(body)
        total += len(body) + 1  # the "\n" the join puts between pages

    return "\n".join(chunks), offsets


#: Prose — three or more lowercase letters in a row. Its *absence* is what says
#: the text between a marker and the article after it is structural (a marker, a
#: Part banner, a heading number) rather than the tail of the article before it.
PROSE = re.compile(r"[a-z]{3,}")


def article_at(
    position: int, ordered: list[tuple[int, int, str]], text: str
) -> str | None:
    """The article whose span contains ``position``.

    ``ordered`` is sorted by start, so the containing span is found by binary
    search rather than by a running cursor that can lose its place.

    **The lead-in case.** An amendment that inserts something opens its bracket
    *before* the heading of what it inserts — before a Part's banner::

        1[PART IX
        THE PANCHAYATS
        243. Definitions.—In this Part, ...

    or simply before an article's own number::

        1[21A. Right to education.—The State shall provide ...

    Either way the marker sits ahead of where that article's text begins, so by
    position alone it belongs to the article before it — or, when it lands exactly
    on the seam between two spans, to no article at all and is dropped. The first
    is how the 73rd came out as having omitted Article 242 rather than as having
    created the Panchayats; the second is how the 86th lost Article 21A, the
    entire point of that amendment.

    The test is therefore whether any *prose* separates the marker from the
    article after it. Structural text — a marker, a Part banner, a heading
    number — has no run of lowercase letters in it, and its absence means the
    marker is introducing what follows rather than trailing what came before.
    """
    low, high = 0, len(ordered) - 1
    found: str | None = None
    following: int | None = None

    while low <= high:
        middle = (low + high) // 2
        start, end, name = ordered[middle]
        if position < start:
            following = middle
            high = middle - 1
        elif position >= end:
            low = middle + 1
        else:
            found = name
            following = middle + 1
            break

    if following is not None and following < len(ordered):
        gap = text[position:ordered[following][0]]
        if len(gap) < 200 and not PROSE.search(gap):
            return ordered[following][2]

    return found


#: **What this dataset does and does not claim.**
#:
#: `articlesAffected` is *the articles whose printed text carries a footnote
#: citing this amendment*. That is precise and checkable, and it is not quite
#: the same as everything the amendment did.
#:
#: The gap is block insertions. An amendment that adds a whole Part opens one
#: bracket before the Part banner and closes it after the Part's last article,
#: so a single marker stands for sixteen articles. Following that bracket was
#: tried and abandoned: the brackets do not balance in the extracted text — the
#: Part IX marker never returns to depth zero within forty thousand characters
#: — so matching them produces either nothing or a span that smears one
#: amendment across half the Constitution. Guessing is worse than under-
#: reporting here, so the link is only recorded where the document states it.
#:
#: The effect is that an amendment which rewrote a whole Part shows the
#: articles inside it that were separately annotated, not all of them.
MAX_BRACKET = 60_000
MAX_ARTICLES_PER_MARKER = 40


def bracket_end(text: str, opening: int) -> int | None:
    """Where the bracket opened at ``opening`` closes, allowing for nesting.

    Returns None when it does not close within [MAX_BRACKET], which happens
    wherever the extraction dropped a bracket — including, awkwardly, the one
    around Part IX. Callers fall back to single-article attribution there.
    """
    depth = 0
    limit = min(len(text), opening + MAX_BRACKET)
    for index in range(opening, limit):
        character = text[index]
        if character == "[":
            depth += 1
        elif character == "]":
            depth -= 1
            if depth == 0:
                return index
    return None


def articles_in(
    start: int, end: int, ordered: list[tuple[int, int, str]]
) -> list[str]:
    """Every article whose text overlaps ``[start, end)``."""
    return [
        name
        for span_start, span_end, name in ordered
        if span_start < end and span_end > start
    ]


def parse_notes(block: str) -> dict[int, str]:
    """The numbered footnotes printed beneath one page."""
    notes: dict[int, str] = {}
    starts = list(NOTE_START.finditer(block))
    for position, match in enumerate(starts):
        end = starts[position + 1].start() if position + 1 < len(starts) else len(block)
        notes[int(match.group(1))] = unwrap(block[match.end(): end])
    return notes


def citations_in(
    note: str, fallback: tuple[int, int, str] | None
) -> list[tuple[int, int, str]]:
    """Every amendment a footnote names, as (number, year, action).

    **The verb is read per citation, not per note.** A single footnote often
    tells a whole history, and the verbs in it govern different Acts::

        Original Part IX ... was omitted by the Constitution (Seventh
        Amendment) Act, 1956 ... and subsequently ins. by the Constitution
        (Seventy-third Amendment) Act, 1992.

    Taking one verb for the whole note and applying it to both citations
    recorded the 73rd Amendment — which created the Panchayats — as having
    omitted Article 243. So each citation is governed by the last action word
    appearing before it and after the citation before it, which is how the
    sentence actually reads.

    A note reading "by s. 2 *ibid.*" names no Act and inherits the previous
    note's, which is what ``fallback`` is for.
    """
    found: list[tuple[int, int, str]] = []
    cursor = 0

    for match in CITATION.finditer(note):
        number = ordinal_to_int(match.group(1))
        if number:
            found.append((number, int(match.group(2)), action_in(note[cursor:match.start()])))
        cursor = match.end()

    if not found and fallback and re.search(r"\bibid\b", note, re.I):
        number, year, _ = fallback
        found.append((number, year, action_in(note)))
    return found


def action_in(window: str) -> str:
    """The action word governing a citation: the last one before it."""
    best: tuple[int, str] | None = None
    for name, pattern in ACTIONS:
        for match in pattern.finditer(window):
            if best is None or match.start() > best[0]:
                best = (match.start(), name)
    return best[1] if best else "amended"


def main() -> None:
    pages = load_pages()
    expected = [
        str(a["article"])
        for a in json.loads(ARTICLES_PATH.read_text(encoding="utf-8"))
        if str(a["article"]) != "0"
    ]

    amendments: dict[int, Amendment] = {}
    pairs: set[tuple[int, str, str]] = set()

    # One pass over the whole body establishes where every article sits, using
    # the same slicing that produces the corpus itself. Positions are absolute,
    # so nothing downstream has to keep track of where it has got to.
    text, offsets = stitch(pages, BODY_FIRST_PAGE, BODY_LAST_PAGE)
    spans = article_spans(text, expected)
    ordered = sorted(
        ((start, end, name) for name, (start, end) in spans.items()),
        key=lambda item: item[0],
    )
    print(f"located {len(ordered)} of {len(expected)} articles in the body")

    for index in range(BODY_FIRST_PAGE, BODY_LAST_PAGE):
        raw_body, raw_notes = split_footnotes(pages[index])
        body = strip_page_furniture(raw_body)
        notes = parse_notes(raw_notes)
        if not notes:
            continue

        base = offsets[index - BODY_FIRST_PAGE]

        previous: tuple[int, int] | None = None
        for marker in MARKER.finditer(body):
            note = notes.get(int(marker.group(1)))
            if not note:
                continue

            position = base + marker.start()

            # Where the bracket does close, it names every article it wraps —
            # which for an inserted Part is the whole Part. Where it does not,
            # fall back to the single article carrying the marker rather than
            # guessing at a span.
            touched: list[str] = []
            opening = text.find("[", position, position + 6)
            if opening != -1:
                closing = bracket_end(text, opening)
                if closing is not None:
                    touched = articles_in(opening, closing, ordered)
                    if len(touched) > MAX_ARTICLES_PER_MARKER:
                        touched = []

            if not touched:
                single = article_at(position, ordered, text)
                touched = [single] if single else []
            if not touched:
                continue

            found = citations_in(note, previous)
            if found:
                previous = found[-1]

            for number, year, action in found:
                amendment = amendments.setdefault(number, Amendment(number, year))
                # The earliest year seen is the Act's own; later mentions in a
                # combined note belong to the other Act named in it.
                amendment.year = min(amendment.year, year)

                effective = EFFECTIVE.search(note)
                if effective and not amendment.effective:
                    day, month, y = effective.groups()
                    amendment.effective = f"{y}-{int(month):02d}-{int(day):02d}"

                for article in touched:
                    if (number, article, action) in pairs:
                        continue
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
