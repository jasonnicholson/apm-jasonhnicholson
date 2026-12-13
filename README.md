# AI agent setup

User-scope configuration for **Claude Code** and **GitHub Copilot CLI**, managed
with [APM](https://github.com/microsoft/apm). This repo lives at `~/.apm`: the
APM user home. One command rebuilds the setup on any machine.

## What lives where

| Owner | What | Deployed to |
|---|---|---|
| This repo (`apm.yml`) | Third-party skills, pinned by commit | `~/.claude/skills/`, `~/.agents/skills/` |
| This repo (`packages/mine/`) | My own skills, instructions, agents, prompts, hooks | see table below |
| MathWorks installer | MATLAB/Simulink skills, `matlab` MCP server | `~/.claude/skills/`, `~/.copilot/skills/`, `~/.claude.json`, `~/.copilot/mcp-config.json` |
| Not managed | Runtime state (history, sessions, caches), credentials, `~/.claude/settings.json` preferences, `~/.claude/skills/synced/` (the Claude app's own) | |

Don't hand-edit anything that apm or the MathWorks installer deploys. Change the
source and reinstall.

## New machine

1. Install MATLAB first if you want the MATLAB toolkit.
2. Get this repo into `~/.apm`. If apm is already installed, `~/.apm` already
   exists, so a plain `git clone` fails. Use:
   ```bash
   git -C ~/.apm init -b main
   git -C ~/.apm remote add origin <this repo's URL>
   git -C ~/.apm fetch origin && git -C ~/.apm checkout -f main
   ```
3. Run:
   ```bash
   ~/.apm/bootstrap.sh
   ```
   `bootstrap.sh` installs apm if it's missing and runs `apm install -g --frozen`
   (deploys exactly what `apm.lock.yaml` pins). It then downloads the pinned
   MathWorks `agentic-toolkit-installer` release and runs it with no prompts.
   Set `SKIP_MATLAB=1` to skip the MathWorks step.

## Everyday tasks

| Task | Command (run in `~/.apm`) |
|---|---|
| Apply changes after editing `apm.yml` or `packages/mine/` | `apm install -g` |
| See what's deployed and from where | `apm list -g` (add `-t copilot` for Copilot) |
| Check for newer upstream commits | `apm outdated` |
| Update a dependency | Change its `#<commit>` in `apm.yml`, then `apm install -g` |
| Add a skill from GitHub | Add `owner/repo/path/to/skill#<commit>` under `dependencies.apm` |
| Update MathWorks toolkits | Bump `MW_INSTALLER_VERSION` / `MW_TOOLKIT_PINS` in `bootstrap.sh`, rerun it |

Commit `apm.yml` and `apm.lock.yaml` together.

## My own content: `packages/mine/.apm/`

| Put files in | Claude Code gets | Copilot CLI gets |
|---|---|---|
| `skills/<name>/SKILL.md` | `~/.claude/skills/` | `~/.agents/skills/` |
| `instructions/<name>.instructions.md` | `~/.claude/rules/` | `~/.copilot/instructions/` |
| `agents/<name>.agent.md` | `~/.claude/agents/` | `~/.copilot/agents/` |
| `prompts/<name>.prompt.md` | `~/.claude/commands/` (slash command) | `~/.copilot/prompts/` |
| `hooks/hooks.json` | merged into `~/.claude/settings.json` | `~/.copilot/hooks/` |

Global instructions (the old `~/.claude/CLAUDE.md`) are in
`instructions/global.instructions.md`.

## Gotchas

- **Own content must be a package.** At user scope apm ignores files in
  `~/.apm/.apm/` and rejects relative paths like `./packages/mine`. That's why
  `apm.yml` lists it as `~/.apm/packages/mine`.
- **Only Markdown in `agents/`.** apm skips any other file there with a warning,
  so don't add `.gitkeep` placeholders.
- **`commands/` is ignored.** Use `prompts/` for slash commands.
- **Plugin repos are listed per skill.** A repo with `.claude-plugin/` (such as
  `mattpocock/skills`) installs at user scope as a native Claude plugin. apm
  then registers it in `~/.claude/settings.json` with an absolute,
  machine-specific path. Native plugins also don't load in git worktrees or
  `claude -p`. Listing each skill path deploys plain skills instead. When
  upstream adds a skill, add its line here.
- **Don't add the MATLAB MCP server here.** The MathWorks installer writes it,
  and two owners would fight over it.
