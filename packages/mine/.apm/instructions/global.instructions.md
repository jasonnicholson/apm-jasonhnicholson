---
description: Global personal preferences (tooling, commits)
applyTo: "**"
---
# Global instructions

## Python
- Use `uv` for Python work: `uv run` to run scripts and tools, `uv add`/`uv remove`
  for dependencies, `uv venv` for environments, `uvx` for one-off tools.
  Don't use `pip`, `python -m venv`, or `poetry` directly.

## Node.js
- Use `pnpm` for Node.js work: `pnpm install`, `pnpm add`/`pnpm remove`,
  `pnpm run <script>`, `pnpm dlx` for one-off tools.
  Don't use `npm`, `npx`, or `yarn`.

## Git commits
- Use Conventional Commits for commit messages: `type(scope): summary`
  (e.g. `feat:`, `fix:`, `docs:`, `refactor:`, `test:`, `chore:`).
- Do not add Claude attribution to commits: no `Co-Authored-By: Claude ...` trailer,
  and no Claude name or email as author or committer.
