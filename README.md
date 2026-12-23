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
| `matlab-setup.sh` | Per-release `matlab-r20xxx` commands, app shortcuts and Claude Code MCP servers; points `matlab`, `mex` and the `matlab` MCP server at the default release; `matlab-local.md` describing them | `~/.local/bin/`, `~/.local/share/applications/`, `~/.claude.json`, `~/.claude/rules/matlab-local.md` |
| Not managed | Runtime state (history, sessions, caches), credentials, `~/.claude/settings.json` preferences, `~/.claude/skills/synced/` (the Claude app's own) | |

Don't hand-edit anything that apm or the MathWorks installer deploys. Change the
source and reinstall.

## New machine

1. Install MATLAB first if you want the MATLAB toolkit. If your releases aren't
   in `/usr/local/MATLAB`, `/opt/MATLAB` or `~/MATLAB`, copy
   `local.env.example` to `~/.apm/local.env` (git-ignored) and set
   `MATLAB_INSTALL_DIRS` there.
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
   Last, `matlab-setup.sh` sets up every MATLAB release it finds.
   Set `SKIP_MATLAB=1` to skip both MATLAB steps.

## Everyday tasks

**Always pass `-g`.** Without it, apm treats `~/.apm` as a *project*. It
deploys stray copies into `~/.apm/.claude`, `.agents` and `.github`, and fails on
the native plugin. `apm-guard.sh` makes apm refuse instead. Source it from
`~/.bashrc`:

```bash
[ -f ~/.apm/apm-guard.sh ] && . ~/.apm/apm-guard.sh
```

| Task | Command (run in `~/.apm`) |
|---|---|
| Apply changes after editing `apm.yml` or `packages/mine/` | `apm install -g` |
| See what's deployed and from where | `apm list -g` (add `-t copilot` for Copilot) |
| Check for newer upstream commits | `apm outdated -g` |
| Move pins to the newest upstream release | `apm update -g` (shows the plan, asks first) |
| Pin a dependency to a specific commit | Change its `#<commit>` in `apm.yml`, then `apm install -g` |
| Add a skill from GitHub | Add `owner/repo/path/to/skill#<commit>` under `dependencies.apm` |
| Update MathWorks toolkits | Bump `MW_INSTALLER_VERSION` / `MW_TOOLKIT_PINS` in `bootstrap.sh`, rerun it |
| Installed or removed a MATLAB release or update, or changed the default | `~/.apm/matlab-setup.sh` (default release: `MATLAB_DEFAULT_RELEASE` in `local.env`) |

Commit `apm.yml` and `apm.lock.yaml` together.

**If you ran apm without `-g` here:** delete the untracked `.agents/`,
`.claude/` and `.github/` folders inside `~/.apm` (`git status` shows them),
then rerun with `-g`. If apm then says "no trustworthy local deployment
baseline" for skills in `~/.agents/skills/`, move those skill folders aside and
rerun. They're regenerated from the pinned package.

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
- **`mattpocock/skills` is a native Claude plugin.** Any repo with
  `.claude-plugin/` installs that way at user scope. That keeps its
  `mattpocock-skills:` prefix, so its `code-review` doesn't hide Claude Code's
  built-in `/code-review`. Copilot gets the same skills as plain skills in
  `~/.agents/skills/`. Costs:
  - apm registers the plugin in `~/.claude/settings.json` as a `directory`
    marketplace with an absolute path (`~/.agents/plugins`). It names that
    marketplace `apm-u-<hash of the path>` and records both in `apm.lock.yaml`.
    apm offers no way to avoid this at user scope.
  - On a machine with a different home path, `apm install -g --frozen` refuses.
    `bootstrap.sh` detects that, sets the lockfile aside and resolves from
    `apm.yml`, which pins every commit. The lockfile on that machine then
    differs in two lines (marketplace name and path).
  - Native plugins don't load in git worktrees or `claude -p`.
  - The alternative is listing each skill path
    (`mattpocock/skills/skills/engineering/tdd#<commit>`). That deploys plain
    skills with no absolute path, but drops the prefix.
- **Plugin fingerprint errors.** If switching between those two forms gives
  "does not match its locked fingerprint", restore the `apm.lock.yaml` from when
  the plugin was last installed (`git checkout <commit> -- apm.lock.yaml`), then
  run `apm install -g` again.
- **Don't add MATLAB MCP servers to `apm.yml`.** The MathWorks installer writes
  `matlab`, and apm refuses to take over an entry it didn't create. Version-named
  servers would also put install paths and release names in this public repo.
  `matlab-setup.sh` adds them instead, finding releases on each machine.
- **Version-named MCP servers are opt-in.** List releases in
  `MATLAB_MCP_RELEASES` in `local.env`; the rest get only a command and a
  shortcut. Claude Code only records on/off per
  project (`disabledMcpServers` in `~/.claude.json`). `matlab-setup.sh` turns a
  server off in every existing project when it first adds it; in folders opened
  later it starts on until you turn it off with `/mcp`.
- **MATLAB app icons need the window's exact class.** GNOME shows the MATLAB
  icon only when a shortcut's `StartupWMClass` equals the window's class.
  `matlab-setup.sh` writes `MATLAB R2026b Update 4` style classes from
  `VersionInfo.xml`. They change with each update, so rerun it after updating.
  R2024b and earlier use `MATLAB R2024b - home use` style classes; set
  `MATLAB_LICENSE_LABEL` in `local.env` to match your window title.
- **Rerun `matlab-setup.sh` after the MathWorks installer.** The installer rewrites
  the `matlab` server without `--matlab-root`, so it falls back to the first
  `matlab` on PATH.
