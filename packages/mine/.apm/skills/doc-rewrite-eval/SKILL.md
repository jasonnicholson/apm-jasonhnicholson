---
name: doc-rewrite-eval
description: Rewrite a long document for one reader and measure whether it got better, with frozen questions, fresh blind readers, a lost-facts audit and a blind grader.
disable-model-invocation: true
---

# Rewrite a document and measure it

The user names a document, its **reader** (who they are, what they already know) and any sources to read first (review comments, specs). The measurement is a **reader test**: fresh subagents that see only the page answer frozen questions, and a blind grader scores them. Run it on the old page as the baseline and on every page you want to compare.

The user may give their own models, word budget or file for moved material; theirs win. Defaults:

| Role | Model | Effort |
| --- | --- | --- |
| Readers | Haiku | default |
| Lost-facts audit | Opus | high |
| Grader | Sonnet | medium |

Keep a working folder in the scratchpad: `questions.md`, `pages/<label>/<file>` (one read-only snapshot per measured version), `answers/`, `sealed/` (grader keys). Scripts are in this skill's `scripts/` folder; run them with `uv run --no-project python -I`.

## Steps

### 1. Questions: stop for approval

Read the sources the user named, then write 10 questions this reader would ask of the document. For each, write key points (a), (b), (c) and the source file that settles each one. Take the key points from the specs and the code, never from the page, so a wrong page scores wrong. Format: [prompts/questions-template.md](prompts/questions-template.md).

Show the questions and stop. When the user approves, freeze them: `chmod a-w questions.md` and `sha256sum questions.md > questions.sha256`. Check the hash before every later reader or grader run.

### 2. Baseline reader test

Snapshot the old page into `pages/old/`. Launch 3 fresh readers in parallel with [prompts/reader.md](prompts/reader.md), filling in `{READER}` (the reader from the request), `{PAGE}` and `{QUESTIONS}` (questions only, no key points). Every later reader run uses this exact prompt; only `{PAGE}` changes. Save each reply as `answers/old-r<N>.json`, then:

```bash
uv run --no-project python -I scripts/words_read.py pages/old/<file> answers/old-r1.json > answers/old-r1.words.json
```

**Words read** is the word offset of the end of the reader's quote. A quote not found counts as the whole page; report how many were not found.

Done when: 3 answer sets saved, each with 10 answers and its words-read file.

### 3. Outline: stop for approval

For each section of the current page, say **keep**, **move** (to which file) or **delete** (why). Give a word target. Planning history, per-module detail and decision logs usually move to a notes file next to the specs, verbatim, so citations to them still resolve.

Show the outline and stop.

### 4. Rewrite

Write what the system does first. Main point first, short sentences, active voice, one name per concept. Keep diagrams, identifiers and must/should/may wording exactly. Count words with the same counter every time.

Then fix inbound links: grep the repository for the old file name and every old section title, flag number and anchor, and update each reference. Apply the edits with a script that asserts each old string occurs the expected number of times, so a miss fails loudly.

Done when: the page is under the word target, every grep for an old name returns only intended hits, and the tests and linters pass.

### 5. Lost-facts audit

Launch one fresh subagent with [prompts/audit.md](prompts/audit.md). It lists every rule and decision of the old page and marks each **kept**, **moved** (where), **deleted on purpose** (why) or **lost**, and checks the new wording against the sources.

Fix every lost item and every contradiction on the page. Nothing may be lost. If the audit changed the page, any reader answers taken on the earlier version are void: snapshot the fixed page as a new label.

### 6. Reader test on the new page, then blind grading

Snapshot the final page into `pages/new/` and repeat step 2 with 3 **new** readers, the same model and the same prompt; save as `answers/new-r<N>.json`.

Blind and grade:

```bash
uv run --no-project python -I scripts/blind.py --answers answers --sets old-r1,old-r2,old-r3,new-r1,new-r2,new-r3 --seed <date> --out grader --key sealed/key.json
```

Give the grader only `questions.md` and `grader/grader-input.json`, with [prompts/grader.md](prompts/grader.md). It must not learn which set is which. Then unblind:

```bash
uv run --no-project python -I scripts/score.py grader/grades.json sealed/key.json
```

`score.py` sums the per-question grades itself; graders get their own totals wrong.

Done when: every set has 10 grades and the per-page means are computed from them.

### 7. Report

Show the user:

- the length, mean words read and mean grade per page, and per-question grades;
- what improved and what regressed, with the reader wording that caused each regression;
- the audit list in summary: counts per status, the lost items restored, the contradictions fixed;
- every departure from the approved outline;
- test and lint results;
- where the page and the evaluation report are.

Write the same into an evaluation report file the user can keep. Commit and push only when asked.

## Comparing later versions

When the user edits the page again and asks to rerun, snapshot it as a new label, run 3 fresh readers, and grade them together with the old page's answer sets in one new blind grading. The same answers can score half a point apart in two gradings, so compare pages only within one grading, and say so in the report. A fix that is not rerun is not measured: say that too.

## Gotchas

- Readers read the page in one call, so words read is a proxy: how far into the page the answer sits.
- Readers who reach a worked example tend to answer from it and skip a nearby rule; put the rule inside the example if it matters.
- A table row that names one path ("Is kept in: Sphinx's log") reads as the only path; state the general rule in a sentence before the table.
- A tool run inside the repo may create files such as `uv.lock`; remove what you created before committing.
