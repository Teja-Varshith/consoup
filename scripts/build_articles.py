"""Build the articles corpus from the official text.

    python scripts/fetch.py && python scripts/build_articles.py

Replaces `assets/constitution.json`, which until now was an undated third-party
dump from 2020 with three defects: Article 320 missing outright though it is in
force, nothing added after 2019 (no 342A, no 338B), and twenty-odd repealed
articles simply absent rather than marked — leaving holes a reader could not
tell from a bug.

**The table of contents is the index, the body is the text.**

Parsing headings out of the body alone is fragile. The body is littered with
footnote apparatus: an article may open ``3[2A.``, ``4268A.`` (a superscript 4
glued to 268A) or ``[132A.``, and a pattern loose enough to catch all three
also catches line-initial numbers inside quoted Acts. The first attempt at this
silently lost four articles that way.

So this reads the document's own table of contents first — which is clean,
numbered, carries no footnote markers, and is generated from the same source —
and uses it as the authoritative list of article numbers and titles. The body
is then walked *once, in that order*, looking for each expected number in turn.
Anything the body fails to yield is reported rather than quietly dropped.
"""

from __future__ import annotations

import json
import re
import sys
from dataclasses import dataclass

from lib_source import (
    PROJECT_DIR,
    body_text,
    load_pages,
    split_footnotes,
    strip_page_furniture,
    unwrap,
)

OUTPUT_PATH = PROJECT_DIR / "assets" / "constitution.json"

#: Pages holding the table of contents for articles, and the body itself.
TOC_FIRST_PAGE, TOC_LAST_PAGE = 3, 30
PREAMBLE_PAGE = 31
BODY_FIRST_PAGE, BODY_LAST_PAGE = 32, 283

#: A table-of-contents line: an optional "[" marking an article omitted in
#: full, then the number, then a full stop.
#:
#: Two quirks of the printed text are allowed for here. The full stop may be
#: preceded by a space (``239AA .``), and the number may carry a hyphen wherever
#: an ``I`` or an ``O`` would otherwise be read as a digit — which the source
#: does both after the digits (``243-I``, ``371-I``) and inside the letter run
#: (``243Z-I``, ``243Z-O``). The hyphen is dropped by `normalise`, since the app
#: routes on ``243ZI``. Each of these quirks silently cost articles when it was
#: not handled.
TOC_ENTRY = re.compile(r"^[ \t]*(\[)?[ \t]*(\d{1,3}[-A-Z]{0,4})[ \t]*\.", re.M)

#: Where the contents stop being articles and start being schedules.
TOC_END = re.compile(r"^\s*(?:THE\s+)?(?:FIRST\s+SCHEDULE|SCHEDULES)\s*$", re.M | re.I)

#: The full stop that closes a contents entry — optionally inside the brackets
#: that mark an omitted article, and always at the end of a printed line.
TITLE_END = re.compile(r"\.\s*\]?[ \t]*(?=\n|$)")

#: An article the source prints only to record that it is no longer in force.
REPEALED = re.compile(r"\b(Omitted|Rep\.|Repealed)\b", re.I)

#: The banner opening a new Part, alone on its line.
#:
#: These sit *between* the last article of one Part and the first of the next,
#: so slicing from one heading to the next sweeps them onto the tail of the
#: article above — Article 11 ended "...matters relating to citizenship. PART
#: III FUNDAMENTAL RIGHTS General". One per Part boundary, twenty-four in all.
PART_BANNER = re.compile(r"^[ \t]*(?:\d{1,2}[ \t]*\*?\[)?[ \t]*PART\s+[IVXLC]+[A-Z]?[ \t]*$")


@dataclass
class TocEntry:
    number: str
    title: str
    #: The contents wraps an article omitted in full in square brackets. That
    #: bracket is the only marker on some of them — the word "Omitted" sits on
    #: the following line and is cut with the rest of the entry — so it has to
    #: be carried through rather than re-derived from the title later.
    omitted: bool


@dataclass
class Article:
    number: str
    title: str
    description: str
    repealed: bool = False

    def to_json(self) -> dict:
        record = {
            "article": self.number,
            "title": self.title,
            "description": self.description,
        }
        # Written only when true, so the common record stays as small as it was.
        if self.repealed:
            record["repealed"] = True
        return record


def sort_key(number: str) -> tuple[int, str]:
    """Document order: 21 before 21A before 22, 243 before 243ZG."""
    match = re.match(r"^(\d+)([A-Z]*)$", number)
    return (int(match.group(1)), match.group(2)) if match else (10_000, number)


def clean(text: str) -> str:
    """Strip the source's footnote apparatus, leaving the text as it now reads.

    The printed text carries three kinds of marker, none of which is part of
    the law:

    * ``1[...]`` — a superscript note number opening a bracket around wording
      that some amendment inserted or substituted.
    * ``1***`` — a note number followed by stars, marking words an amendment
      removed. Dropping both leaves the sentence as amended, which is the
      sentence in force.
    * bare ``[...]`` — brackets around an article the amendment omitted in
      full, or around substituted wording such as "not more than [seven] other
      Judges".

    In every one of those cases the brackets are typographic apparatus and the
    text inside is the operative text, so removing the markers and keeping the
    contents yields exactly what is in force today. The amendment history is
    not lost by this — it lives in the footnotes, which `build_amendments.py`
    reads separately and far more precisely than a bracket could express.
    """
    text = re.sub(r"\s*\d{1,2}\s*\*\*\*", "", text)
    text = text.replace("***", "")
    text = re.sub(r"\d{1,2}\s*\*?\[", "", text)
    text = text.replace("[", "").replace("]", "")
    text = re.sub(r"[ \t]{2,}", " ", text)
    return text.strip()


def normalise(number: str) -> str:
    """``243-I`` becomes ``243I`` — the spelling the app already routes on."""
    return number.replace("-", "")


def parse_toc(pages: list[str]) -> list[TocEntry]:
    """The authoritative article index, in document order."""
    text = "\n".join(pages[TOC_FIRST_PAGE:TOC_LAST_PAGE])

    end = TOC_END.search(text)
    if end:
        text = text[: end.start()]

    entries: list[TocEntry] = []
    matches = list(TOC_ENTRY.finditer(text))

    for index, match in enumerate(matches):
        number = normalise(match.group(2))
        if sort_key(number)[0] > 395:
            continue

        stop = matches[index + 1].start() if index + 1 < len(matches) else len(text)
        chunk = text[match.end(): stop]

        # A contents entry is one sentence and ends at the first full stop that
        # closes a line. Everything after that belongs to something else: a
        # "PART XVII" banner, or an unnumbered group heading like "The Governor"
        # — both of which sit between entries and would otherwise be swallowed
        # into the title above them. Wrapped titles are safe from this because
        # a wrap never falls on a full stop; it breaks mid-phrase.
        cut = TITLE_END.search(chunk)
        title = chunk[: cut.end()] if cut else chunk
        title = clean(unwrap(title)).strip().rstrip(".").strip()

        entries.append(
            TocEntry(number=number, title=title, omitted=bool(match.group(1)))
        )

    # The contents list each article once; anything repeated is a running
    # header or a mis-read, and the first occurrence is the real one.
    seen: dict[str, TocEntry] = {}
    for entry in entries:
        seen.setdefault(entry.number, entry)

    return sorted(seen.values(), key=lambda entry: sort_key(entry.number))


def article_spans(text: str, numbers: list[str]) -> dict[str, tuple[int, int]]:
    """Where each article's text begins and ends within ``text``.

    Searching for one expected number at a time — rather than for "anything
    that looks like a heading" — is what makes this robust against the footnote
    markers glued to the front of headings, and against line-initial numbers
    inside quoted Acts.

    Returned as spans rather than as the text itself so that callers who need
    to know *which article a given position falls in* can ask. `build_amendments`
    does exactly that: it has the position of a footnote marker and needs the
    article carrying it. Its first attempt walked the pages keeping its own
    running cursor, which got stuck the first time a heading did not match and
    then filed every later amendment against one stranded article.
    """
    found: dict[str, tuple[int, int]] = {}
    cursor = 0

    for number in numbers:
        # The body may hyphenate the letter suffix where the contents does not,
        # or the other way about — "243I" and "243-I" are the same article — and
        # may put a space before the full stop.
        # A hyphen may sit before the letters or inside them, and the body does
        # not always agree with the contents about it, so allow one between
        # every pair of characters rather than at one fixed position.
        digits, letters = re.match(r"^(\d+)([A-Z]*)$", number).groups()
        spelling = re.escape(digits) + "".join(r"[-‐-―]?" + ch for ch in letters)

        # Optional leading note marker, optional bracket, then this number.
        pattern = re.compile(
            r"(?:^|\n)[ \t]*(?:\d{1,2}[ \t]*\*?\[?)?[ \t]*\[?[ \t]*"
            + spelling
            + r"[ \t]*\.[ \t]",
        )
        match = pattern.search(text, cursor)
        if not match:
            continue
        # Both edges are kept: the text of this article begins where its own
        # heading ends, and stops where the *next* heading begins. Using the
        # next heading's end instead leaves its number stranded on the tail of
        # this one — "...except according to procedure established by law. 21A."
        found[number] = (match.start(), match.end())
        cursor = match.end()

    # Each article runs to the start of the next one that was actually located.
    ordered = sorted(found.items(), key=lambda item: item[1][0])
    spans: dict[str, tuple[int, int]] = {}
    for index, (number, (_, body_start)) in enumerate(ordered):
        body_end = ordered[index + 1][1][0] if index + 1 < len(ordered) else len(text)
        spans[number] = (body_start, body_end)

    return spans


def slice_bodies(text: str, numbers: list[str]) -> dict[str, str]:
    """Each article's own text, keyed by number."""
    return {
        number: text[start:end].strip()
        for number, (start, end) in article_spans(text, numbers).items()
    }


def drop_trailing_banner(raw: str) -> str:
    """Cut the next Part's heading off the end of this article's text.

    Done on the raw slice, before the line breaks are reflowed away, because
    the banner is identifiable as a line of its own ("PART III") and stops being
    so once it has been unwrapped into the sentence before it. Everything from
    that line to the end goes: what follows it is the Part's title, sometimes a
    chapter banner, and sometimes a group heading — all of it structure, none of
    it the article's text.
    """
    lines = raw.split("\n")
    for index, line in enumerate(lines):
        if PART_BANNER.match(line):
            return "\n".join(lines[:index])
    return raw


def parse_preamble(pages: list[str]) -> Article:
    """The Preamble, filed as article ``0``.

    It is not an article and the contents does not number it, but the corpus has
    always carried it at position zero and the app leans on that: Parts are
    resolved by slicing the flat list between each Part's first article, so
    dropping the entry would shift every boundary by one.

    Its page goes through the same footnote split as every other. Reading the
    page raw left the rule and both of its footnotes — "Subs. by the
    Constitution (Forty-second Amendment) Act, 1976 ... for SOVEREIGN
    DEMOCRATIC REPUBLIC" — pasted onto the end of the Preamble itself, which is
    the one passage in the book most likely to be read closely.
    """
    body, _ = split_footnotes(pages[PREAMBLE_PAGE])
    text = clean(unwrap(strip_page_furniture(body)))
    start = text.find("WE, THE PEOPLE OF INDIA")
    if start < 0:
        sys.exit("Preamble not found on its expected page.")

    return Article(number="0", title="Preamble", description=text[start:].strip())


def build() -> list[Article]:
    pages = load_pages()
    index = parse_toc(pages)
    if len(index) < 400:
        sys.exit(f"Contents yielded only {len(index)} articles — layout changed?")

    text = body_text(pages, BODY_FIRST_PAGE, BODY_LAST_PAGE)
    bodies = slice_bodies(text, [entry.number for entry in index])

    articles: list[Article] = [parse_preamble(pages)]
    for entry in index:
        block = clean(unwrap(drop_trailing_banner(bodies.get(entry.number, ""))))

        # The body heading repeats the title before the text; drop it back off.
        split = re.match(r"^(.{2,320}?)\s*[—–]\s*", block, re.S)
        description = block[split.end():] if split else block

        # Part XVI's contents is printed as a two-column table — every number in
        # one column, every title in the other — which flattens into a run of
        # bare numbers followed by a run of orphaned titles. Articles 330, 332
        # and 334 come out of it with no title at all. The body heading says the
        # same thing and survives the flattening, so it stands in.
        title = entry.title
        if len(title) < 3 and split:
            title = split.group(1).strip().rstrip(".").strip()

        articles.append(
            Article(
                number=entry.number,
                title=title,
                description=description.strip(),
                repealed=(
                    entry.omitted
                    or bool(REPEALED.search(title))
                    or bool(REPEALED.search(description[:160]))
                ),
            )
        )

    return articles


def main() -> None:
    articles = build()

    missing = [a.number for a in articles if not a.description]
    numbers = [a.number for a in articles]

    print(f"contents index : {len(articles)} articles")
    print(f"  repealed     : {sum(a.repealed for a in articles)}")
    print(f"  no body text : {len(missing)} -> {missing[:20]}")
    print(f"  duplicates   : {sorted({n for n in numbers if numbers.count(n) > 1})}")

    for probe in ("1", "31D", "132A", "268A", "320", "329A", "342A", "359A", "395"):
        found = next((a for a in articles if a.number == probe), None)
        print(f"  {probe:5} -> {'MISSING' if not found else found.title[:48]!r}")

    OUTPUT_PATH.write_text(
        json.dumps([a.to_json() for a in articles], ensure_ascii=False, indent=1),
        encoding="utf-8",
    )
    print(f"\nwrote {OUTPUT_PATH} ({OUTPUT_PATH.stat().st_size:,} bytes)")


if __name__ == "__main__":
    main()
