"""The quiz questions, checked against the text bundled in the app.

    python scripts/build_quiz.py     # writes assets/quiz.json

The questions live in scripts/quiz/, one file a topic, and the read-and-match
lessons in scripts/quiz/lessons.py. They were written by an
AI model (Claude) in December 2026 and not checked by a lawyer; the app says so.

Every question names its source (an article, schedule or amendment) and quotes
it. The build fails if the quoted words are not in that source, so a question
cannot cite something the app does not say, and one whose source later changes
is caught the next time this runs. It cannot tell whether the answer is right.
"""

import hashlib
import json
import random
import re
import sys
from importlib import import_module
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets"
OUT = ASSETS / "quiz.json"

#: In the order the app lists them.
TOPICS = ("basics", "rights", "principles", "executive", "parliament", "judiciary",
          "states", "federal", "local", "institutions", "schedules")


def strings(value):
    if isinstance(value, str):
        yield value
    elif isinstance(value, dict):
        for item in value.values():
            yield from strings(item)
    elif isinstance(value, list):
        for item in value:
            yield from strings(item)


def plain(text: str) -> str:
    """Spacing, footnote marks and quote styles differ; the words must not."""
    text = re.sub(r"\d\[|\[|\]", "", text)
    text = text.translate(str.maketrans("“”‘’", "\"\"''"))
    return re.sub(r"\s+", " ", text).strip()


def load_sources() -> dict[str, str]:
    def read(name):
        return json.loads((ASSETS / name).read_text(encoding="utf-8"))

    sources = {}
    for a in read("constitution.json"):
        sources[f"A{a['article']}"] = plain(f"{a['title']} {a['description']}")
    for s in read("schedules.json"):
        sources[f"S{s['number']}"] = plain(" ".join(strings(s)))
    for m in read("amendments.json"):
        sources[f"M{m['number']}"] = plain(" ".join(strings(m)))
    return sources


def lessons(sources: dict[str, str], failures: list[str]) -> list[dict]:
    """The lessons in scripts/quiz/lessons.py, their pairs held to the same rule."""
    written = import_module("lessons").LESSONS
    out = []
    for topic in TOPICS:
        pages = []
        for title, text, pairs in written[topic]:
            for ref, quote, term, _ in pairs:
                if ref not in sources or plain(quote) not in sources[ref]:
                    failures.append(f"lesson {topic}: {term!r} quotes words not in {ref}: {quote!r}")
            for side in (2, 3):
                if len({p[side] for p in pairs}) != len(pairs):
                    failures.append(f"lesson {topic}: {title!r} repeats a term or meaning")
            pages.append({
                "title": title, "text": text,
                "pairs": [{"term": t, "meaning": m, "source": ref} for ref, _, t, m in pairs],
            })
        out.append({"topic": topic, "pages": pages})
    return out


def build() -> tuple[dict, list[str]]:
    sys.path.insert(0, str(Path(__file__).resolve().parent / "quiz"))
    sources = load_sources()
    failures, topics, questions, asked = [], [], [], set()

    for topic in TOPICS:
        module = import_module(topic)
        topics.append({"id": topic, "name": module.LABEL})
        for ref, quote, ask, right, *wrong in module.QUESTIONS:
            def check(ok, problem):
                if not ok:
                    failures.append(f"{topic}: {ask!r} {problem}")

            check(ref in sources, f"cites {ref}, which does not exist")
            check(plain(quote) in sources.get(ref, ""), f"quotes words not in {ref}: {quote!r}")
            check(len(wrong) == 3, "needs exactly three wrong answers")
            check(len({right, *wrong}) == 4, "repeats an option")
            check(ask not in asked, "is asked twice")
            asked.add(ask)

            # From the question's own words, so ids and option order hold
            # still when other questions are added or removed.
            ident = hashlib.sha1(ask.encode()).hexdigest()[:10]
            options = [right, *wrong]
            random.Random(ident).shuffle(options)
            questions.append({
                "id": ident, "topic": topic, "question": ask, "options": options,
                "answer": options.index(right), "source": ref, "quote": quote,
            })

    check_unique = len({q["id"] for q in questions}) == len(questions)
    if not check_unique:
        failures.append("two questions share an id")
    # Mixed, so that neighbours (which the daily quiz takes) differ in topic.
    questions.sort(key=lambda q: hashlib.sha1(f"order:{q['id']}".encode()).hexdigest())
    taught = lessons(sources, failures)
    return {"topics": topics, "questions": questions, "lessons": taught}, failures


def main() -> None:
    bank, failures = build()
    if failures:
        print("\n".join(failures))
        sys.exit(f"{len(failures)} problems; nothing written")
    OUT.write_text(json.dumps(bank, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"{len(bank['questions'])} questions and {len(bank['lessons'])} lessons in {len(bank['topics'])} topics")


if __name__ == "__main__":
    main()
