"""Words read to reach each quoted answer: words from the top of the page to the quote's end.

Usage: uv run --no-project python -I words_read.py PAGE ANSWERS.json
A quote not found (after normalising spaces, quotes and markdown marks) counts as the whole page.
"""

import json
import re
import sys
from pathlib import Path


def norm(text: str) -> str:
    text = text.replace("’", "'").replace("“", '"').replace("”", '"')
    text = re.sub(r"[*`|]", "", text)
    return re.sub(r"\s+", " ", text).strip().lower()


def main() -> None:
    page = Path(sys.argv[1]).read_text(encoding="utf-8")
    answers = json.loads(Path(sys.argv[2]).read_text(encoding="utf-8"))
    flat = norm(page)
    total = len(page.split())
    out = []
    for item in answers:
        quote = norm(item.get("quote", ""))
        pos = flat.find(quote) if quote else -1
        if pos < 0 and quote:
            # try the longest prefix of at least 6 words that is found
            words = quote.split()
            for n in range(len(words) - 1, 5, -1):
                pos = flat.find(" ".join(words[:n]))
                if pos >= 0:
                    quote = " ".join(words[:n])
                    break
        if pos < 0:
            read, found = total, False
        else:
            read, found = len(flat[: pos + len(quote)].split()), True
        out.append({"q": item["q"], "words_read": read, "found": found})
    print(json.dumps({"total_words": total, "per_question": out}))


main()
