"""Unblind a grader's reply and sum the grades per set and per page.

Usage: uv run --no-project python -I score.py GRADES.json KEY.json

GRADES.json is the grader's reply: {"A": [{"q": 1, "grade": "right"}, ...], ...}.
Any "totals" field in it is ignored; the sums are computed here.
KEY.json maps labels to sets named <page>-r<N>, as blind.py writes it.
"""

import json
import sys
from collections import defaultdict
from pathlib import Path

POINTS = {"right": 1.0, "partial": 0.5, "wrong": 0.0}


def main() -> None:
    grades = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    key = json.loads(Path(sys.argv[2]).read_text(encoding="utf-8"))

    by_page: dict[str, dict[str, list[float]]] = defaultdict(dict)
    for label, set_name in key.items():
        rows = sorted(grades[label], key=lambda r: r["q"])
        page = set_name.rsplit("-r", 1)[0]
        by_page[page][set_name] = [POINTS[r["grade"]] for r in rows]

    for page, sets in by_page.items():
        totals = {s: sum(v) for s, v in sorted(sets.items())}
        mean = sum(totals.values()) / len(totals)
        n_q = len(next(iter(sets.values())))
        per_q = [sum(v[i] for v in sets.values()) for i in range(n_q)]
        print(f"{page}: per set {totals}, mean {mean:.2f}")
        print(f"  per question (max {len(sets)}): {per_q}")


main()
