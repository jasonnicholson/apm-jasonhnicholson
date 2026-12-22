---
description: Global personal preferences (tooling, commits)
applyTo: "**"
---
# Global instructions

## General instructions

Start every reply by referring to me, Scoob.

```text
Scoob, ...
```

## Glossary
- When a project has a glossary (`GLOSSARY.md`, or one its instructions name),
  hold me to its words. When I use a word it lists under _Avoid_, use a defined
  term with another meaning, or use a loose word for a defined term, say so
  right away, name the glossary term, and use that term from then on. When no
  term fits what I mean, propose one.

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

## MATLAB MCP servers
- `matlab` is the default MATLAB MCP server. Use it unless told otherwise.
- Version-named servers (`matlab-r20xxa`/`matlab-r20xxb`) each run one specific
  installed release. They're Claude Code only and off by default; the user turns
  them on with /mcp.
- `~/.claude/rules/matlab-local.md`, generated on each machine, lists the
  installed releases and what each server is for.
