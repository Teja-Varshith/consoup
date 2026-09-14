"""Write a plain-English rendering of every article into the corpus.

    set GROQ_API_KEY=...
    python scripts/gen_plain_words.py estimate          # free, no API calls
    python scripts/gen_plain_words.py run --limit 12    # trial, eyeball the output
    python scripts/gen_plain_words.py run               # the rest
    python scripts/gen_plain_words.py apply             # write into the corpus
    python scripts/gen_plain_words.py review 21A 368    # read specific ones back

The reader's second tab has shown "Not yet put in plain words" for every one of
the 507 articles since the app was built: `Article.simplified` is read by the UI
and exists on no record. This fills it.

**Why a pipeline and not a call from the app.** The plain reading of an article
is the same words for every reader, so it is content, not a per-request answer.
Written once into `assets/constitution.json`, it ships with the app: no key in
the client, no network on the reading path, no cost per open, and it works with
no signal — which is most of the point of a bundled corpus.

**Generated, then reviewed.** Nothing here is authoritative. The enacted text
sits beside it in the app and the screen says which is which. Parts III and IV
are what most readers open, so read those before shipping — `review` prints
them next to the original.

**Resumable by construction.** Every finished article is appended to a JSONL
checkpoint as it lands. Re-running `run` skips whatever is already there, so a
dropped connection, a rate limit, or a Ctrl-C costs only the requests in flight.
`apply` is a separate step so the corpus is never left half-written.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
import threading
import time
from concurrent.futures import ThreadPoolExecutor, as_completed
from dataclasses import dataclass

from lib_source import PROJECT_DIR, SOURCES_DIR

ARTICLES_PATH = PROJECT_DIR / "assets" / "constitution.json"
CHECKPOINT_PATH = SOURCES_DIR / "plain_words.jsonl"

#: The most capable of Groq's publicly-priced production models.
#: `llama-3.3-70b-versatile` is enterprise-only and 404s on a standard key.
MODEL = "openai/gpt-oss-120b"

#: USD per million tokens, for the estimate. Confirm against Groq's pricing
#: page before relying on the figure — it is quoted here so the estimate can be
#: read without a network call, which also means it can go stale.
PRICE_IN, PRICE_OUT = 0.15, 0.60

#: Free-tier keys sit well under the 250K TPM / 1K RPM the docs quote for this
#: model, and eight workers walked straight into 429s. Three is slower and
#: finishes; the backoff in `generate` covers the rest.
WORKERS = 3

#: This is a reasoning model: the token budget is spent on reasoning *first*,
#: and only what is left becomes the answer. At 700 the longer articles used the
#: lot thinking and returned empty content — which looked like a failure and was
#: really a budget. Roomy enough that reasoning can never crowd out the answer.
MAX_OUTPUT_TOKENS = 2500

#: Rewording a provision is not a problem that repays deep reasoning, and every
#: token spent on it is a token not spent on the answer.
REASONING_EFFORT = "low"

SYSTEM = """You rewrite provisions of the Constitution of India into plain English.

Your reader is an Indian adult with no legal training, reading on a phone. Aim \
at the reading level of a Class 8 textbook.

Rules, in order of importance:

1. Do not change the meaning. Every obligation, condition, exception, time \
limit, number, majority, and named office or body in the original must survive \
in yours. If the original says "may", do not write "must".
2. Do not add anything. No examples, no history, no consequences, no opinion \
about whether the provision is good. If the original does not say it, it does \
not appear.
3. Explain general legal vocabulary inline, in a few words: "writ of habeas \
corpus (an order to produce a detained person before the court)", "domicile \
(permanent home)".
4. NEVER describe what a named thing contains. If the text says "the Fourth \
Schedule", "article 368", "Part III" or "the Council of States", write exactly \
that and nothing more. Do not add "(list of union territories)" or "(procedure \
for amending the Constitution)" or any other gloss of your own. You will \
sometimes be wrong, and a confident wrong description of a Schedule is worse \
than no description at all. This rule outranks rule 3.
5. Short sentences. Active voice. Say "the government must" rather than "it \
shall be the duty of the State to".
6. Where the provision has numbered or lettered clauses, keep them in the same \
order and keep their original labels — (a), (b), (1), (2). Do not renumber \
them, do not merge them, and do not turn one clause into several.
7. Be shorter than the original. One or two sentences for a short article; \
proportionately more for a long one, but never longer than what you were given.
8. If the provision was repealed or omitted, say only that, in one sentence.

Output the plain-English rendering and nothing else. No heading, no title, no \
quotation marks, no preamble such as "This article says" or "In simple terms", \
and no closing remark."""

_print_lock = threading.Lock()


def log(message: str) -> None:
    with _print_lock:
        print(message, flush=True)


@dataclass
class Article:
    number: str
    title: str
    text: str
    repealed: bool


def load_articles() -> list[Article]:
    raw = json.loads(ARTICLES_PATH.read_text(encoding="utf-8"))
    return [
        Article(
            number=str(entry["article"]),
            title=entry.get("title", ""),
            text=entry.get("description", ""),
            repealed=bool(entry.get("repealed")),
        )
        for entry in raw
    ]


def pending(articles: list[Article], done: dict[str, str]) -> list[Article]:
    """Articles still needing a plain rendering.

    Repealed articles are skipped: the corpus keeps them so the numbering has no
    unexplained holes, but they carry no text to put into plain words, and the
    screen already says they were omitted.
    """
    return [
        article
        for article in articles
        if article.text.strip()
        and not article.repealed
        and article.number not in done
    ]


def read_checkpoint() -> dict[str, str]:
    if not CHECKPOINT_PATH.exists():
        return {}

    done: dict[str, str] = {}
    for line in CHECKPOINT_PATH.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line:
            continue
        try:
            record = json.loads(line)
        except json.JSONDecodeError:
            # A half-written final line is the normal shape of an interrupted
            # run, and costs one article rather than the whole checkpoint.
            continue
        if record.get("simplified"):
            done[str(record["article"])] = record["simplified"]
    return done


_write_lock = threading.Lock()


def append_checkpoint(number: str, simplified: str) -> None:
    line = json.dumps(
        {"article": number, "simplified": simplified}, ensure_ascii=False
    )
    with _write_lock:
        with CHECKPOINT_PATH.open("a", encoding="utf-8") as handle:
            handle.write(line + "\n")


#: Openers the instruction forbids but a model still reaches for now and then.
PREAMBLE = re.compile(
    r"^\s*(?:in\s+(?:simple|plain)\s+(?:terms|words|english)\s*[:,-]?\s*"
    r"|(?:this|the)\s+article\s+(?:says|states|means|provides)\s*(?:that)?\s*[:,-]?\s*"
    r"|plain\s+english\s*[:,-]\s*"
    r"|here(?:'s| is)\s+[^.\n]{0,40}[:,-]\s*)",
    re.I,
)


#: Spaces that are not a space. A model reaches for these around numbers and
#: units — "6 to 14 years" with a narrow no-break space — and they survive into
#: the asset invisibly, where they break naive search and render inconsistently
#: across Android versions. Folded to an ordinary space on the way in.
EXOTIC_SPACE = re.compile(r"[       ﻿]")


#: Hyphens that are not a hyphen — the model writes "law‑making" with a
#: non-breaking hyphen. Same problem as the spaces: invisible, and it breaks
#: a search for the word someone actually typed.
EXOTIC_HYPHEN = re.compile("[‐‑‒−]")


def tidy(text: str) -> str:
    """Strip the wrappers a model adds despite being told not to."""
    text = EXOTIC_SPACE.sub(" ", text)
    text = EXOTIC_HYPHEN.sub("-", text)
    text = text.strip()
    text = re.sub(r"^```[a-z]*\s*|\s*```$", "", text).strip()

    # Repeated, because "Here's a plain version: In simple terms, ..." happens.
    for _ in range(3):
        stripped = PREAMBLE.sub("", text, count=1).strip()
        if stripped == text:
            break
        text = stripped

    # A rendering wrapped whole in quotes reads as a citation of the original,
    # which is exactly the confusion the screen is trying to avoid.
    if len(text) > 2 and text[0] in "\"“" and text[-1] in "\"”":
        text = text[1:-1].strip()

    # Removing "In simple terms, " leaves the sentence starting mid-flow on a
    # lowercase word. Only the first letter is touched, so "the State" becomes
    # "The State" while "habeas corpus" further along keeps its case.
    if text[:1].islower():
        text = text[0].upper() + text[1:]

    return text


def estimate_tokens(text: str) -> int:
    """Rough token count. English prose runs about 3.8 characters per token."""
    return max(1, round(len(text) / 3.8))


def prompt_for(article: Article) -> str:
    return (
        f"Article {article.number} — {article.title}\n\n{article.text}"
        if article.title
        else f"Article {article.number}\n\n{article.text}"
    )


def command_estimate(args: argparse.Namespace) -> None:
    articles = load_articles()
    done = read_checkpoint()
    todo = pending(articles, done)

    system_tokens = estimate_tokens(SYSTEM)
    input_tokens = sum(
        system_tokens + estimate_tokens(prompt_for(a)) for a in todo
    )
    # Rule 6 caps the rendering below the original; half its length is a fair
    # central guess and errs high on the short articles that dominate.
    output_tokens = sum(
        min(MAX_OUTPUT_TOKENS, max(60, estimate_tokens(a.text) // 2)) for a in todo
    )

    cost = input_tokens / 1e6 * PRICE_IN + output_tokens / 1e6 * PRICE_OUT

    print(f"model            : {MODEL}")
    print(f"articles total   : {len(articles)}")
    print(f"  already done   : {len(done)}")
    print(f"  repealed/empty : {sum(1 for a in articles if a.repealed or not a.text.strip())}")
    print(f"  to generate    : {len(todo)}")
    print()
    print(f"input tokens  ~ {input_tokens:>9,}  @ ${PRICE_IN}/M  = ${input_tokens / 1e6 * PRICE_IN:.3f}")
    print(f"output tokens ~ {output_tokens:>9,}  @ ${PRICE_OUT}/M = ${output_tokens / 1e6 * PRICE_OUT:.3f}")
    print(f"estimated cost  ~ ${cost:.2f}")
    print()
    print("Estimates only — token counts are approximated from character length,")
    print("and the prices above are quoted from Groq's published rates for this")
    print("model. Confirm both before relying on the figure.")


class EmptyAnswer(RuntimeError):
    """The model spent its budget reasoning and returned no answer."""


def generate(client, article: Article, retries: int = 6) -> str:
    """One article, with backoff on rate limits and transient failures."""
    for attempt in range(retries):
        try:
            response = client.chat.completions.create(
                model=MODEL,
                max_tokens=MAX_OUTPUT_TOKENS,
                temperature=0.2,
                reasoning_effort=REASONING_EFFORT,
                messages=[
                    {"role": "system", "content": SYSTEM},
                    {"role": "user", "content": prompt_for(article)},
                ],
            )
            answer = tidy(response.choices[0].message.content or "")
            if answer:
                return answer
            raise EmptyAnswer(f"no content (finish={response.choices[0].finish_reason})")
        except Exception as error:  # noqa: BLE001 - one article must not stop the run
            status = getattr(error, "status_code", None)
            retryable = (
                isinstance(error, EmptyAnswer)
                or status in (408, 409, 429, 500, 502, 503, 504)
                or status is None
            )
            if not retryable or attempt == retries - 1:
                raise

            # Honour the server's own backoff where it gives one.
            wait = 2**attempt
            headers = getattr(getattr(error, "response", None), "headers", None)
            if headers:
                try:
                    wait = max(wait, float(headers.get("retry-after", 0)))
                except (TypeError, ValueError):
                    pass
            log(f"  {article.number}: {status or 'network'}, retrying in {wait:.0f}s")
            time.sleep(wait)

    raise RuntimeError("unreachable")


def command_run(args: argparse.Namespace) -> None:
    try:
        from groq import Groq
    except ImportError:
        sys.exit("The Groq SDK is required: pip install groq")

    if not os.environ.get("GROQ_API_KEY"):
        sys.exit("GROQ_API_KEY is not set.")

    articles = load_articles()
    done = read_checkpoint()
    todo = pending(articles, done)

    if args.limit:
        todo = todo[: args.limit]
    if not todo:
        print("Nothing to do — every article already has a plain rendering.")
        return

    SOURCES_DIR.mkdir(parents=True, exist_ok=True)
    client = Groq(max_retries=0)  # retries are handled in `generate`

    print(f"generating {len(todo)} of {len(articles)} articles on {MODEL}")
    started = time.time()
    failures: list[tuple[str, str]] = []
    completed = 0

    with ThreadPoolExecutor(max_workers=args.workers) as pool:
        futures = {pool.submit(generate, client, a): a for a in todo}
        for future in as_completed(futures):
            article = futures[future]
            try:
                simplified = future.result()
            except Exception as error:  # noqa: BLE001
                failures.append((article.number, str(error)[:120]))
                continue

            if not simplified:
                failures.append((article.number, "empty response"))
                continue

            append_checkpoint(article.number, simplified)
            completed += 1
            if completed % 25 == 0 or completed == len(todo):
                log(f"  {completed}/{len(todo)} in {time.time() - started:.0f}s")

    print(f"\ndone: {completed} written, {len(failures)} failed, "
          f"{time.time() - started:.0f}s")
    for number, reason in failures[:15]:
        print(f"  FAILED {number}: {reason}")
    if failures:
        print("\nRe-run the same command — finished articles are skipped.")
    print(f"\nCheckpoint: {CHECKPOINT_PATH}")
    print("Review with `review`, then write into the corpus with `apply`.")


def command_apply(args: argparse.Namespace) -> None:
    done = read_checkpoint()
    if not done:
        sys.exit(f"No checkpoint at {CHECKPOINT_PATH} — run `run` first.")

    raw = json.loads(ARTICLES_PATH.read_text(encoding="utf-8"))
    written = 0
    for entry in raw:
        simplified = done.get(str(entry["article"]))
        if simplified:
            entry["simplified"] = simplified
            written += 1

    ARTICLES_PATH.write_text(
        json.dumps(raw, ensure_ascii=False, indent=1), encoding="utf-8"
    )
    print(f"wrote `simplified` onto {written} of {len(raw)} articles")
    print(f"{ARTICLES_PATH} ({ARTICLES_PATH.stat().st_size:,} bytes)")
    print("\nRun `python scripts/validate.py` before committing.")


def command_review(args: argparse.Namespace) -> None:
    """Print renderings beside their originals, for a human to read."""
    done = read_checkpoint()
    by_number = {a.number: a for a in load_articles()}

    wanted = args.articles or sorted(done)[: args.limit]
    for number in wanted:
        article = by_number.get(number)
        simplified = done.get(number)
        if not article or not simplified:
            print(f"\n=== {number}: not generated")
            continue

        print(f"\n{'=' * 72}")
        print(f"Article {article.number} — {article.title}")
        print(f"{'-' * 72}")
        print(f"ENACTED  : {article.text[:600]}")
        print(f"{'-' * 72}")
        print(f"PLAIN    : {simplified}")


def main() -> None:
    # The Windows console defaults to cp1252, which cannot encode the dashes and
    # quotes the corpus is full of — `review` died on a narrow no-break space
    # rather than printing the article it was asked for.
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(encoding="utf-8", errors="replace")

    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)

    sub.add_parser("estimate", help="count the work and its cost, offline")

    run = sub.add_parser("run", help="generate renderings into the checkpoint")
    run.add_argument("--limit", type=int, help="stop after this many articles")
    run.add_argument("--workers", type=int, default=WORKERS)

    sub.add_parser("apply", help="write the checkpoint into the corpus")

    review = sub.add_parser("review", help="print renderings beside the originals")
    review.add_argument("articles", nargs="*", help="e.g. 21A 368")
    review.add_argument("--limit", type=int, default=10)

    args = parser.parse_args()
    {
        "estimate": command_estimate,
        "run": command_run,
        "apply": command_apply,
        "review": command_review,
    }[args.command](args)


if __name__ == "__main__":
    main()
