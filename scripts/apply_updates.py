"""Bring the generated corpus up to date with law made after the 2024 edition.

    python scripts/build_articles.py && python scripts/build_amendments.py
    python scripts/apply_updates.py          # then this, always last

The official consolidated text is "as on 1st May, 2024". The Constitution (One
Hundred and Seventh Amendment) Act, 2026 changed eight articles after that. The
wording here is copied from the Act as published in the Gazette of India,
Extraordinary, Part II Section 1, No. 53, 12 December 2026:
https://egazette.gov.in/WriteReadData/2026/278682.pdf

Every replacement must match exactly as many times as stated, or nothing is
written. Running it twice is safe: an article already updated is left alone.
"""

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ARTICLES = ROOT / "assets" / "constitution.json"
AMENDMENTS = ROOT / "assets" / "amendments.json"
SCHEDULES = ROOT / "assets" / "schedules.json"
TITLES = Path(__file__).resolve().parent / "amendment_titles.json"

ACT = "the Constitution (One Hundred and Seventh Amendment) Act, 2026"
CENSUS = "until the relevant figures for the first census taken after the year 2026 have been published"
LATEST = f"latest published census figures available on the date of the commencement of {ACT}"

# article -> [(old, new, expected count)]
EDITS = {
    "54": [(
        "“State” includes the National Capital Territory of Delhi and the Union territory of *Puducherry.",
        "“State” includes the Union territory of Jammu and Kashmir, the National Capital Territory of Delhi and the Union territory of Puducherry.", 1)],
    "55": [(CENSUS, "until the year 2051", 1)],
    "81": [
        ("five hundred and thirty", "eight hundred and fifteen", 1),
        ("not more than twenty members", "not more than thirty-five members", 1),
        (CENSUS, "until the year 2051", 1),
        ("2001 census", LATEST, 1)],
    "82": [
        (CENSUS, "until the year 2051", 1),
        ("on the basis of the 1971 census", "in accordance with article 334A", 1),
        ("2001 census", LATEST, 1)],
    "170": [
        ("not more than five hundred,", "not more than six hundred and fifty,", 1),
        (CENSUS + ", be construed as a reference to the 2001 census",
         "until the year 2051, be construed as a reference to the " + LATEST, 1),
        (CENSUS, "until the year 2051", 1),
        ("on the basis of the 1971 census", "in accordance with article 334A", 1),
        ("2001 census", LATEST, 1)],
    "330": [(
        CENSUS + ", be construed as a reference to the 2001 census",
        "until the year 2051, be construed as a reference to the " + LATEST, 1)],
    "332": [
        ("the taking effect, under article 170, of the re-adjustment, on the basis of the first census after the year 2026",
         "the readjustment, under article 170, takes effect after the year 2051", 1),
        ("on the basis of the first census after the year 2026", "after the year 2051", 1)],
}

_ALL = ("the House of the People, the Legislative Assembly of a State, the Legislative Assembly of the "
        "National Capital Territory of Delhi, the Legislative Assembly of the Union territory of Puducherry "
        "{} the Legislative Assembly of the Union territory of Jammu and Kashmir")
A334A_TITLE = "Reservation of seats for women to take effect"
A334A = (
    "(1) Notwithstanding anything in the foregoing provisions of this Part or Part VIII, the reservation of "
    f"seats for women in {_ALL.format('and')} shall take effect after the first delimitation exercise "
    f"undertaken upon the commencement of {ACT}: Provided that for the purposes of giving immediate effect to "
    "such reservation, the delimitation so undertaken shall provide for an increase of fifty per cent. in— "
    "(a) the number of seats allocated to each State and Union territory in the House of the People; and "
    "(b) the total number of seats in the Legislative Assembly of each State and Union territory, over and "
    "above the number of seats existing immediately before such delimitation. "
    f"(2) The reservation of seats for women in {_ALL.format('and')} shall cease to have effect on the "
    "expiration of a period of fifteen years from the commencement of the Constitution (One Hundred and Sixth "
    "Amendment) Act, 2023 unless Parliament may by law extend the period for such further time as it may "
    "specify in this behalf. "
    f"(3) The reservation of seats for women in {_ALL.format('and')} shall be allotted by rotation in a State "
    "or a Union territory, by such authority and in such manner, as Parliament may by law determine. "
    f"(4) Nothing in this article shall affect any representation in {_ALL.format('or')} until the "
    "dissolution of the then existing House of the People or the Legislative Assembly of a State or Union territory."
)

# The Kerala (Alteration of Name) Act, 2026 (Bill 155-F, sections 3 to 7), in force
# from 25 August 2026. Old Acts listed in the Ninth Schedule keep their names.
KERALAM = [("31A", "Tamil Nadu and Kerala,", "Tamil Nadu and Keralam,"),
           ("290A", "the State of Kerala every year", "the State of Keralam every year")]
KERALAM_SCHEDULES = [("5. Kerala The territories", "5. Keralam The territories"),
                     ("9. Kerala — 9", "9. Keralam — 9")]

# The official text still prints the wording of the 99th Amendment, which the
# Supreme Court struck down: Supreme Court Advocates-on-Record Association v.
# Union of India, decided 16 October 2015.
# The text is left as printed and the reader is told beside it.
NJAC_ARTICLES = ["124", "124A", "124B", "124C", "127", "128", "217", "222", "224", "224A"]
NJAC_NOTE = (
    "The words here about the National Judicial Appointments Commission are not in force. The Supreme "
    "Court struck down the Ninety-ninth Amendment, which added them, on 16 October 2015 (Supreme Court "
    "Advocates-on-Record Association v. Union of India). Judges are appointed through the collegium "
    "system that applied before that amendment."
)

# Words the PDF extraction ran together.
REPAIRS = [("19", "unionsor co-operative", "unions or co-operative")]


def main() -> int:
    articles = json.loads(ARTICLES.read_text("utf8"))
    by = {a["article"]: a for a in articles}
    problems = []

    for number, edits in EDITS.items():
        text = by[number]["description"]
        if "One Hundred and Seventh Amendment" in text or edits[0][1] in text:
            continue
        for old, new, count in edits:
            found = text.count(old)
            if found != count:
                problems.append(f"article {number}: expected {count}, found {found}: {old[:60]!r}")
            text = text.replace(old, new)
        by[number]["description"] = text

    by["334A"]["title"] = A334A_TITLE
    by["334A"]["description"] = A334A
    for number in NJAC_ARTICLES:
        by[number]["note"] = NJAC_NOTE
    for number, old, new in REPAIRS:
        by[number]["description"] = by[number]["description"].replace(old, new)

    for number, old, new in KERALAM:
        text = by[number]["description"]
        if new not in text:
            if text.count(old) != 1:
                problems.append(f"article {number}: {old!r} not found once")
            by[number]["description"] = text.replace(old, new)
    schedules = SCHEDULES.read_text("utf8")
    for old, new in KERALAM_SCHEDULES:
        if new not in schedules:
            if schedules.count(old) != 1:
                problems.append(f"schedules: {old!r} not found once")
            schedules = schedules.replace(old, new)

    titles = {t["number"]: t for t in json.loads(TITLES.read_text("utf8"))}
    amendments = {a["number"]: a for a in json.loads(AMENDMENTS.read_text("utf8"))}
    changed = list(EDITS) + ["334A"]
    amendments[107] = {
        "number": 107, "year": 2026,
        "name": "The Constitution (One Hundred and Seventh Amendment) Act, 2026",
        "effective": "2026-12-12",
        "summary": "Substituted article 334A. Amended articles 54, 55, 81, 82, 170, 330, 332.",
        "articlesAffected": changed,
        "changes": [{"article": n, "action": "substituted" if n == "334A" else "amended"} for n in changed],
    }
    for number, t in titles.items():
        entry = amendments.setdefault(number, {
            "number": number, "year": t["year"], "name": t["name"], "effective": None,
            "summary": "", "articlesAffected": [], "changes": []})
        if entry["year"] != t["year"]:
            problems.append(f"amendment {number}: year {entry['year']} in text, {t['year']} in titles")
        entry["title"], entry["gist"] = t["title"], t["gist"]
        # Twenty amendments leave no footnote against an article.
        entry["summary"] = entry["summary"] or t["gist"]
        for n in t.get("articles", []):
            if n not in by:
                problems.append(f"amendment {number}: no article {n}")
            elif n not in entry["articlesAffected"]:
                entry["articlesAffected"].append(n)
                entry["changes"].append({"article": n, "action": "amended"})
    if sorted(amendments) != list(range(1, 108)) or set(titles) != set(amendments):
        problems.append("amendments are not exactly 1 to 107 with a title each")

    if problems:
        print("NOTHING WRITTEN\n" + "\n".join(problems).encode("ascii", "replace").decode())
        return 1
    dump = lambda p, d: p.write_text(json.dumps(d, ensure_ascii=False, indent=1) + "\n", "utf8")
    dump(ARTICLES, articles)
    SCHEDULES.write_text(schedules, "utf8")
    dump(AMENDMENTS, [amendments[n] for n in sorted(amendments)])
    print(f"updated 8 articles, noted {len(NJAC_ARTICLES)}; 107 amendments")
    return 0


if __name__ == "__main__":
    sys.exit(main())
