#!/usr/bin/env bash
# Rebuild the user-scope AI agent setup (Claude Code + Copilot CLI) on this machine.
#
# Get this repo into ~/.apm first. If apm is already installed, ~/.apm exists
# (apm writes ~/.apm/shell/), so a plain `git clone` fails; do this instead:
#   git -C ~/.apm init -b main
#   git -C ~/.apm remote add origin <this repo's URL>
#   git -C ~/.apm fetch origin && git -C ~/.apm checkout -f main
# then run:  ~/.apm/bootstrap.sh
#
# Env:
#   SKIP_MATLAB=1   skip the MathWorks agentic toolkit step
set -euo pipefail

# Pins for the MathWorks agentic toolkit (see `agentic-toolkit-installer status`).
MW_INSTALLER_VERSION="v0.4.1"
MW_TOOLKIT_PINS=(
  "matlab-agentic-toolkit=MATK-2026.12.a"
  "simulink-agentic-toolkit=SATK-2026.12.b"
)

step() { printf '\n==> %s\n' "$*"; }

# 1. apm itself
if ! command -v apm >/dev/null 2>&1; then
  step "Installing apm"
  curl -fsSL https://aka.ms/apm-unix | sh
  export PATH="$HOME/.local/bin:$PATH"
fi
apm --version

# 2. Everything apm owns: skills, plugins, instructions, agents, prompts, hooks.
#    --frozen: deploy exactly what apm.lock.yaml pins.
step "apm install -g --frozen"
(cd "$HOME/.apm" && apm install -g --frozen)

# 3. MATLAB/Simulink skills + `matlab` MCP server, owned by the MathWorks installer.
#    Needs MATLAB installed first.
if [[ "${SKIP_MATLAB:-0}" != "1" ]]; then
  step "MathWorks agentic toolkit ($MW_INSTALLER_VERSION)"
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  installer="$tmp/agentic-toolkit-installer"
  curl -fsSL -o "$installer" \
    "https://github.com/matlab/agentic-toolkit-installer/releases/download/${MW_INSTALLER_VERSION}/agentic-toolkit-installer-linux-x64"
  chmod +x "$installer"
  pin_args=()
  for p in "${MW_TOOLKIT_PINS[@]}"; do pin_args+=(--version "$p"); done
  "$installer" install --non-interactive --disable-telemetry "${pin_args[@]}"
  "$installer" status
fi

step "Done. Check with: apm list -g"
