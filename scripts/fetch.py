"""Download the official Constitution PDF and extract its text.

Run once before any of the build scripts::

    python scripts/fetch.py

Both outputs land in `scripts/sources/` and are deliberately git-ignored: they
are a 2.4 MB binary and its 870 KB extraction, reproducible at any time from
the URL below, and neither belongs in the app bundle or in the repository.
"""

from __future__ import annotations

import sys
import urllib.request

from lib_source import PAGE_SEPARATOR, PDF_PATH, PDF_URL, SOURCES_DIR, TEXT_PATH


def download() -> None:
    if PDF_PATH.exists() and PDF_PATH.stat().st_size > 1_000_000:
        print(f"PDF already present ({PDF_PATH.stat().st_size:,} bytes)")
        return

    SOURCES_DIR.mkdir(parents=True, exist_ok=True)
    print(f"Downloading {PDF_URL}")
    # The CDN rejects urllib's default agent with a 403.
    request = urllib.request.Request(PDF_URL, headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(request, timeout=180) as response:
        PDF_PATH.write_bytes(response.read())
    print(f"Saved {PDF_PATH} ({PDF_PATH.stat().st_size:,} bytes)")


def extract() -> None:
    try:
        import pypdf
    except ImportError:
        sys.exit("pypdf is required: pip install pypdf")

    reader = pypdf.PdfReader(PDF_PATH)
    pages = []
    for number, page in enumerate(reader.pages):
        try:
            pages.append(page.extract_text() or "")
        except Exception as error:  # noqa: BLE001 - one bad page must not stop the run
            print(f"  page {number} failed to extract: {error}")
            pages.append("")

    TEXT_PATH.write_text(PAGE_SEPARATOR.join(pages), encoding="utf-8")
    print(f"Extracted {len(pages)} pages to {TEXT_PATH} ({len(''.join(pages)):,} chars)")


if __name__ == "__main__":
    download()
    extract()
