"""Words read to reach each quoted answer: words from the top of the page to the quote's end.

Usage: uv run --no-project python -I words_read.py PAGE ANSWERS.json
Spaces, quotes and markdown marks are normalised first. The status of each answer is "found",
"not_on_page" (the reader gave no quote) or "quote_not_found" (the quote is not in the page);
the last two count as the whole page.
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
    total = len(flat.split())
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
            read, status = total, "quote_not_found" if quote else "not_on_page"
        else:
            read, status = len(flat[: pos + len(quote)].split()), "found"
        out.append({"q": item["q"], "words_read": read, "status": status})
    print(json.dumps({"total_words": total, "per_question": out}))


main()
