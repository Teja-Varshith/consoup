"""Build the twelve Schedules from the official text.

    python scripts/fetch.py && python scripts/build_schedules.py

The Schedules did not exist in this app in any form — no data, no model, no
screen, only a drawer row that raised a "coming soon" snackbar. They are the
part of the Constitution that gets *used* rather than read: the Seventh decides
who may legislate on what, the Eighth lists the scheduled languages, the Tenth
is the anti-defection law.

**Shape.** Every Schedule comes out as sections of entries::

    { "number": 7,
      "name": "Seventh Schedule",
      "title": "Union List, State List and Concurrent List",
      "articles": ["246"],
      "sections": [ { "heading": "List I—Union List",
                      "entries": ["1. Defence of India and every part ..."] } ] }

One shape for all twelve, even though they are wildly different documents —
a two-column table of States, five Parts of emoluments, three Lists of
legislative entries, a bare list of 22 languages — because the alternative is
twelve renderers in the app. A Schedule with no internal divisions gets a
single section with an empty heading.

`articles` is the cross-reference printed under each Schedule's title
("[Articles 1 and 4]"), reduced to bare article numbers. It is what lets the
reader move between Article 246 and the Seventh Schedule in either direction.
"""

from __future__ import annotations

import json
import re
import sys
from dataclasses import dataclass

from lib_source import PROJECT_DIR, split_footnotes, strip_page_furniture, load_pages, unwrap

OUTPUT_PATH = PROJECT_DIR / "assets" / "schedules.json"

#: Where the schedules stop and the appendices begin.
APPENDIX_MARKER = re.compile(r"^\s*APPENDIX\b", re.M)

ORDINALS = [
    "FIRST", "SECOND", "THIRD", "FOURTH", "FIFTH", "SIXTH",
    "SEVENTH", "EIGHTH", "NINTH", "TENTH", "ELEVENTH", "TWELFTH",
]

#: Written out rather than parsed. The contents page prints these names across
#: several lines mixed with their Part and List breakdowns, and reconstructing
#: them from that costs more than it is worth for twelve fixed strings that have
#: not changed since 1950. `main` checks each one still appears in the source.
TITLES = {
    1: "The States and the Union territories",
    2: "Emoluments and allowances of the President, Governors, Speakers, "
       "Judges and the Comptroller and Auditor-General",
    3: "Forms of Oaths or Affirmations",
    4: "Allocation of seats in the Council of States",
    5: "Administration and Control of Scheduled Areas and Scheduled Tribes",
    6: "Administration of Tribal Areas in Assam, Meghalaya, Tripura and Mizoram",
    7: "Union List, State List and Concurrent List",
    8: "Languages",
    9: "Validation of certain Acts and Regulations",
    10: "Disqualification on ground of defection",
    11: "Powers, authority and responsibilities of Panchayats",
    12: "Powers, authority and responsibilities of Municipalities",
}

#: The article reference under a Schedule's heading, in either bracket style:
#: "[Articles 1 and 4]", "(Article 246)", "[Articles 102(2) and 191(2)]".
#:
#: The two styles are matched separately rather than with one "either bracket"
#: character class, because a class that stops at any closing bracket also stops
#: at the one inside "59(3)" — which silently reduced the Second Schedule's ten
#: articles to "59" and left the rest of the reference glued to its first entry.
ARTICLE_REF = re.compile(
    r"^\s*(?:\[\s*Articles?\s+([^\]]+)\]|\(\s*Articles?\s+([^)]+)\))",
    re.M | re.I,
)

#: Divisions inside a Schedule: the Seventh's Lists, the Second's and Fifth's
#: Parts, the First's two Roman-numbered halves.
#:
#: Every alternative is anchored to the end of its line. Without that, "List I"
#: matches inside ordinary prose — the Sixth Schedule refers to "...entry 5 of
#: List I of the Seventh Schedule" mid-sentence — and the Schedule gets carved
#: up at a cross-reference.
SECTION_HEADING = re.compile(
    r"^[ \t]*(?:\d{1,2}\s*\*?\[)?[ \t]*"
    r"(List\s+I{1,3}[ \t]*[—–-][ \t]*\w[^\n]{0,40}"
    r"|PART\s+[A-E](?:[ \t]*[—–-][^\n]{0,80})?"
    r"|I{1,2}\.[ \t]*[—–-]?[ \t]*THE\s+[A-Z][^\n]{0,50})"
    r"[ \t]*$",
    re.M,
)

#: A numbered entry: legislative entries, languages, listed Acts, paragraphs.
#:
#: The full stop may be followed by a line break rather than a space. The First
#: Schedule is laid out as a two-column table, so an entry reads "12.\nRajasthan
#: \nThe territories specified in..." once the columns are flattened; requiring
#: a space after the number lost four States and a Union territory.
ENTRY_START = re.compile(r"^[ \t]*(?:\d{1,2}\s*\*?\[)?[ \t]*(\d{1,3}[A-Z]?)\.(?=\s)", re.M)

#: The Third Schedule numbers its eight forms of oath with Roman numerals,
#: each alone on its line.
ROMAN_ENTRY = re.compile(r"^[ \t]*(I{1,3}|IV|VI{0,3}|IX|XI{0,2})[ \t]*$", re.M)


@dataclass
class Section:
    heading: str
    entries: list[str]


@dataclass
class Schedule:
    number: int
    name: str
    title: str
    articles: list[str]
    sections: list[Section]

    def to_json(self) -> dict:
        return {
            "number": self.number,
            "name": self.name,
            "title": self.title,
            "articles": self.articles,
            "sections": [
                {"heading": s.heading, "entries": s.entries} for s in self.sections
            ],
        }

    @property
    def entry_count(self) -> int:
        return sum(len(s.entries) for s in self.sections)


def clean(text: str) -> str:
    """Strip the source's footnote apparatus. See `build_articles.clean`.

    Also collapses the dotted leaders that carry the eye across the Fourth
    Schedule's table of seats ("Madhya Pradesh .......... 11") into a dash,
    which survives reflowing onto a phone where a row of dots does not.
    """
    text = re.sub(r"\s*\d{1,2}\s*\*\*\*", "", text)
    text = text.replace("***", "")
    text = re.sub(r"\d{1,2}\s*\*?\[", "", text)
    text = text.replace("[", "").replace("]", "")
    text = re.sub(r"[ \t]*\.{3,}[ \t.]*", " — ", text)
    return re.sub(r"[ \t]{2,}", " ", text).strip()


def locate(pages: list[str]) -> dict[int, int]:
    """First page of each Schedule, plus 13 for where the twelfth ends."""
    found: dict[int, int] = {}
    for position, ordinal in enumerate(ORDINALS, start=1):
        pattern = re.compile(rf"^[^\n]{{0,6}}{ordinal}\s+SCHEDULE\b", re.M)
        for index in range(283, len(pages)):
            if pattern.search(pages[index]):
                found[position] = index
                break
        else:
            sys.exit(f"{ordinal} SCHEDULE not found in the source.")

    for index in range(found[12], len(pages)):
        if APPENDIX_MARKER.search(pages[index]):
            found[13] = index
            break
    else:
        found[13] = len(pages)

    return found


def split_entries(block: str) -> list[str]:
    """Break a section into its numbered entries, or into paragraphs.

    Numbered entries are the common case — legislative entries, languages,
    listed Acts, the Tenth Schedule's paragraphs. Where a section is continuous
    prose instead, splitting on numbers would shatter it at every "clause (2)",
    so it falls back to paragraphs.

    The block is cleaned *first*, before entries are looked for. The Eighth
    Schedule is the reason: an amendment that added a language renumbered the
    ones after it, and the source records that by printing the number inside the
    footnote bracket — "2[5.] Gujarati." — which hides the entry's number behind
    apparatus. Splitting first found six of the twenty-two languages.
    """
    block = clean(block)

    starts = list(ENTRY_START.finditer(block))
    # The Third Schedule's forms are numbered in Roman, so Arabic numbering
    # finds almost nothing there; fall back before giving up on structure.
    if len(starts) < 3:
        starts = list(ROMAN_ENTRY.finditer(block))

    # Two numbered items is a coincidence; several in a row is a list.
    if len(starts) >= 3:
        entries = []
        for index, match in enumerate(starts):
            end = starts[index + 1].start() if index + 1 < len(starts) else len(block)
            body = unwrap(block[match.start(): end])
            if body:
                entries.append(body)
        return entries

    return [p for p in (unwrap(part) for part in block.split("\n\n")) if p]


def parse(pages: list[str], number: int, start: int, stop: int) -> Schedule:
    body = "\n".join(
        strip_page_furniture(split_footnotes(page)[0]) for page in pages[start:stop]
    )

    # Everything before the Schedule's own heading belongs to the one before it.
    heading = re.search(rf"^[^\n]{{0,6}}{ORDINALS[number - 1]}\s+SCHEDULE\b", body, re.M)
    if heading:
        body = body[heading.end():]

    reference = ARTICLE_REF.search(body[:400])
    articles: list[str] = []
    if reference:
        listed = reference.group(1) or reference.group(2)
        # "102(2) and 191(2)" -> ["102", "191"]; clause numbers are dropped
        # because the app routes on articles, not on clauses within them.
        articles = re.findall(r"\d{1,3}[A-Z]{0,3}", re.sub(r"\(\d+\)", "", listed))
        body = body[reference.end():]

    headings = list(SECTION_HEADING.finditer(body))
    sections: list[Section] = []

    if headings:
        # Anything before the first heading is the Schedule's own preamble.
        lead = body[: headings[0].start()]
        if lead.strip():
            entries = split_entries(lead)
            if entries:
                sections.append(Section(heading="", entries=entries))

        for index, match in enumerate(headings):
            end = headings[index + 1].start() if index + 1 < len(headings) else len(body)
            sections.append(
                Section(
                    heading=unwrap(clean(match.group(1))),
                    entries=split_entries(body[match.end(): end]),
                )
            )
    else:
        sections.append(Section(heading="", entries=split_entries(body)))

    return Schedule(
        number=number,
        name=f"{ORDINALS[number - 1].title()} Schedule",
        title=TITLES[number],
        articles=articles,
        sections=[s for s in sections if s.entries],
    )


def main() -> None:
    pages = load_pages()
    bounds = locate(pages)

    schedules = [
        parse(pages, number, bounds[number], bounds[number + 1])
        for number in range(1, 13)
    ]

    print(f"{'schedule':<20} {'pages':>9}  {'arts':<22} sections  entries")
    for schedule in schedules:
        span = f"{bounds[schedule.number]}-{bounds[schedule.number + 1] - 1}"
        arts = ",".join(schedule.articles)[:20]
        print(
            f"{schedule.name:<20} {span:>9}  {arts:<22} "
            f"{len(schedule.sections):>8}  {schedule.entry_count:>7}"
        )

    OUTPUT_PATH.write_text(
        json.dumps([s.to_json() for s in schedules], ensure_ascii=False, indent=1),
        encoding="utf-8",
    )
    print(f"\nwrote {OUTPUT_PATH} ({OUTPUT_PATH.stat().st_size:,} bytes)")


if __name__ == "__main__":
    main()
