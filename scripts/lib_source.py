"""Shared access to the official source text.

Everything in this pipeline is built from one document: *The Constitution of
India [As on 1st May, 2024]*, published by the Ministry of Law and Justice,
Legislative Department. It is the consolidated text — every amendment up to the
106th already applied — which is why it is preferred to scraping a hundred
separate amendment acts and re-deriving the current wording ourselves.

The PDF is not committed. `fetch.py` downloads it, and this module reads the
plain-text extraction beside it.

**Page anatomy.** Every body page of the PDF is laid out the same way::

    2                                     <- page number, or a running header
    PART I                                   ("THE CONSTITUTION OF INDIA" plus
    THE UNION AND ITS TERRITORY               a "(Part XIV.—Services...)" line)

    1. Name and territory of the Union.—(1) India, that is Bharat,
    shall be a Union of States.
    1[(2) The States and the territories thereof shall be as specified in
    the First Schedule.]
    ______________________________________  <- footnote rule
    1. Subs. by the Constitution (Seventh Amendment) Act, 1956, s. 2, ...

The footnotes matter as much as the body. Each one records *which amendment*
changed the provision it hangs off — which is how `build_amendments.py` derives
the article-to-amendment mapping from the official text instead of someone
typing it out and getting the 42nd wrong.
"""

from __future__ import annotations

import re
from pathlib import Path

SCRIPTS_DIR = Path(__file__).resolve().parent
SOURCES_DIR = SCRIPTS_DIR / "sources"
PROJECT_DIR = SCRIPTS_DIR.parent

PDF_PATH = SOURCES_DIR / "constitution_of_india.pdf"
TEXT_PATH = SOURCES_DIR / "constitution_raw.txt"

#: The PDF this pipeline is pinned to. Ministry of Law and Justice, 2024.
PDF_URL = (
    "https://cdnbbsr.s3waas.gov.in/s380537a945c7aaa788ccfcdf1b99b5d8f"
    "/uploads/2024/07/20240716890312078.pdf"
)

#: Pages are separated by a form feed when the text is written out.
PAGE_SEPARATOR = "\n\x0c\n"

#: A run of underscores separating body text from the footnotes beneath it.
FOOTNOTE_RULE = re.compile(r"^_{6,}\s*$", re.M)

#: Running headers repeated at the top of nearly every page.
_RUNNING_HEADER = re.compile(r"^THE\s+CONSTITUTION\s+OF\s+INDIA\s*$", re.I)
_PAGE_NUMBER = re.compile(r"^\(?\s*\d{1,3}\s*\)?$")


def load_pages() -> list[str]:
    """Every page of the source document, in order, as extracted text."""
    if not TEXT_PATH.exists():
        raise FileNotFoundError(
            f"{TEXT_PATH} is missing. Run `python scripts/fetch.py` first."
        )
    return TEXT_PATH.read_text(encoding="utf-8").split(PAGE_SEPARATOR)


def split_footnotes(page: str) -> tuple[str, str]:
    """Separate a page's body from the footnotes printed beneath it.

    Returns ``(body, footnotes)``; ``footnotes`` is empty for the many pages
    that carry none.
    """
    parts = FOOTNOTE_RULE.split(page, maxsplit=1)
    if len(parts) == 1:
        return page, ""
    return parts[0], parts[1]


def strip_page_furniture(body: str) -> str:
    """Drop the page number and running headers from the top of a page.

    Only the *leading* run is removed. A line reading "THE CONSTITUTION OF
    INDIA" in the middle of a page is real text — it appears in the enacting
    formula and in several schedules — and deleting every occurrence would
    quietly eat it.

    The second header line names the division being read: "(Part XIV.—Services
    under the Union and the States)" through the articles, "(Seventh Schedule)"
    through the schedules. It is allowed to wrap, so it is matched on bracket
    balance rather than by assuming it fits on one line.

    The bracket test alone is not enough to identify it, because a page can
    genuinely open mid-provision with "(i) where he is a member of any political
    party..."; so a parenthesised opener is only treated as furniture when it
    actually reads as one of those two headers.
    """
    lines = body.split("\n")
    index = 0
    while index < len(lines):
        line = lines[index].strip()

        if not line or _PAGE_NUMBER.match(line) or _RUNNING_HEADER.match(line):
            index += 1
            continue

        if line.startswith("("):
            # Consume until the bracket closes, so a wrapped header goes with it.
            depth = 0
            scan = index
            while scan < len(lines):
                depth += lines[scan].count("(") - lines[scan].count(")")
                scan += 1
                if depth <= 0:
                    break
            joined = " ".join(lines[index:scan])
            if re.match(r"^\(\s*Part\b", joined, re.I) or re.search(
                r"Schedule\s*\)\s*$", joined, re.I
            ):
                index = scan
                continue

        break

    return "\n".join(lines[index:])


def body_text(pages: list[str], start: int, end: int) -> str:
    """Cleaned, concatenated body text for pages ``[start, end)``."""
    out = []
    for page in pages[start:end]:
        body, _ = split_footnotes(page)
        out.append(strip_page_furniture(body))
    return "\n".join(out)


def footnotes_by_page(pages: list[str], start: int, end: int) -> dict[int, str]:
    """Footnote blocks for pages ``[start, end)``, keyed by page index."""
    out = {}
    for index in range(start, min(end, len(pages))):
        _, notes = split_footnotes(pages[index])
        if notes.strip():
            out[index] = notes
    return out


def find_pages(pages: list[str], pattern: str, *, after: int = 0) -> list[int]:
    """Indices of pages containing ``pattern`` (a regex, multiline)."""
    compiled = re.compile(pattern, re.M)
    return [i for i, p in enumerate(pages) if i >= after and compiled.search(p)]


def dehyphenate(text: str) -> str:
    """Rejoin words split across a line break by the PDF's justification.

    Only joins ``letter- \\n letter``, so "twenty-five" spanning a break is
    repaired while a genuine em-dash or a trailing hyphen in "Anglo-" followed
    by a blank line is left alone.
    """
    return re.sub(r"(?<=[a-z])-\n(?=[a-z])", "", text)


def unwrap(text: str) -> str:
    """Turn PDF line-wrapping back into flowing paragraphs.

    The extraction breaks every printed line. A single newline is therefore
    almost always wrapping rather than a paragraph break, so it becomes a space;
    blank lines are kept as real breaks.
    """
    text = dehyphenate(text)
    text = re.sub(r"\n{2,}", "\x00", text)
    text = re.sub(r"\s*\n\s*", " ", text)
    text = text.replace("\x00", "\n\n")
    return re.sub(r"[ \t]{2,}", " ", text).strip()
