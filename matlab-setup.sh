#!/usr/bin/env bash
# Set up every installed MATLAB release for this user. Safe to rerun: run it again
# after installing or removing a release.
#
# For each release found (a folder named R20xxa/b with bin/matlab), it makes:
#   - ~/.local/bin/matlab-r20xxa       command
#   - ~/.local/share/applications/matlab20xxa.desktop   app menu shortcut
#   - matlab-r20xxa                    Claude Code MCP server (user scope), only for
#                                      releases in MATLAB_MCP_RELEASES; turned off in
#                                      every existing project when first added
# and it points `matlab`, `mex` and the `matlab` MCP server at the default release.
# It finally writes ~/.claude/rules/matlab-local.md, which tells Claude what each
# server is for.
#
# Nothing machine-specific lives in this repo: releases are found when this runs.
# Override the defaults in ~/.apm/local.env (not committed; see local.env.example):
#   MATLAB_INSTALL_DIRS     colon-separated folders holding R20xxx installs
#   MATLAB_DEFAULT_RELEASE  release for `matlab`, `mex` and the `matlab` MCP server
#                           (default: newest release that isn't a prerelease)
#   MATLAB_MCP_RELEASES     space-separated releases that get their own MCP server
#                           (default: none, only the `matlab` server)
#   MATLAB_LICENSE_LABEL    license type that R2024b and earlier put in their window
#                           title, e.g. "home use"; needed for their app icons
#
# The `matlab` MCP server itself is written by the MathWorks installer; run this
# after it. The version-named servers copy its command and arguments, adding only
# --matlab-root, so they follow whatever toolkit version the installer set up.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
[[ -f "$here/local.env" ]] && . "$here/local.env"

MATLAB_INSTALL_DIRS="${MATLAB_INSTALL_DIRS:-/usr/local/MATLAB:/opt/MATLAB:$HOME/MATLAB}"
BIN_DIR="$HOME/.local/bin"
APP_DIR="$HOME/.local/share/applications"
CLAUDE_JSON="$HOME/.claude.json"
RULES_FILE="$HOME/.claude/rules/matlab-local.md"

say() { printf '  %s\n' "$*"; }

# --- Find releases ------------------------------------------------------------
declare -A root_of=() prerelease=() desc_of=()
IFS=: read -r -a dirs <<<"$MATLAB_INSTALL_DIRS"
for d in "${dirs[@]}"; do
  for r in "$d"/R20[0-9][0-9][ab]; do
    [[ -x "$r/bin/matlab" ]] || continue
    rel="$(basename "$r")"
    [[ -n "${root_of[$rel]:-}" ]] && continue   # first folder listed wins
    root_of[$rel]="$r"
    # <description> is "Update N", "Prerelease" or empty
    desc_of[$rel]="$(sed -n 's:.*<description>\(.*\)</description>.*:\1:p' "$r/VersionInfo.xml" 2>/dev/null | head -n1)"
    [[ "${desc_of[$rel],,}" == *prerelease* ]] && prerelease[$rel]=1
  done
done
if ((${#root_of[@]} == 0)); then
  echo "matlab-setup: no MATLAB releases found in $MATLAB_INSTALL_DIRS (set MATLAB_INSTALL_DIRS in $here/local.env)" >&2
  exit 1
fi
mapfile -t releases < <(printf '%s\n' "${!root_of[@]}" | sort -r)   # newest first

default="${MATLAB_DEFAULT_RELEASE:-}"
if [[ -z "$default" ]]; then
  for rel in "${releases[@]}"; do
    [[ -z "${prerelease[$rel]:-}" ]] && { default="$rel"; break; }
  done
  default="${default:-${releases[0]}}"
fi
[[ -n "${root_of[$default]:-}" ]] || { echo "matlab-setup: default release $default is not installed" >&2; exit 1; }
say "Releases: ${releases[*]} (default $default)"

# Does this release get its own MCP server? The default never does: `matlab` covers it.
has_mcp() { [[ "$1" != "$default" && " ${MATLAB_MCP_RELEASES:-} " == *" $1 "* ]]; }

lower() { tr '[:upper:]' '[:lower:]' <<<"$1"; }

# --- Commands in ~/.local/bin ---------------------------------------------------
mkdir -p "$BIN_DIR"
for rel in "${releases[@]}"; do
  ln -sfn "${root_of[$rel]}/bin/matlab" "$BIN_DIR/matlab-$(lower "$rel")"
done
ln -sfn "${root_of[$default]}/bin/matlab" "$BIN_DIR/matlab"
ln -sfn "${root_of[$default]}/bin/mex" "$BIN_DIR/mex"
for l in "$BIN_DIR"/matlab-r20[0-9][0-9][ab]; do   # releases since removed
  [[ -L "$l" && ! -e "$l" ]] && { rm -f "$l"; say "Removed stale $l"; }
done

# --- App menu shortcuts ----------------------------------------------------------
# StartupWMClass must equal the class of MATLAB's main window, or GNOME can't tie
# the window to the shortcut and shows a generic icon. MATLAB sets it to:
#   R2025a and later: "MATLAB <release> <description>", the <description> from
#     VersionInfo.xml, e.g. "MATLAB R2026b Update 4". It changes with each update,
#     so rerun this script after installing one.
#   R2024b and earlier (Java desktop): "MATLAB <release> - <license label>", e.g.
#     "MATLAB R2024b - home use". Set MATLAB_LICENSE_LABEL in local.env.
wm_class() {
  local rel="$1"
  if [[ "$rel" < "R2025a" ]]; then
    printf 'MATLAB %s%s' "$rel" "${MATLAB_LICENSE_LABEL:+ - $MATLAB_LICENSE_LABEL}"
  else
    printf 'MATLAB %s%s' "$rel" "${desc_of[$rel]:+ ${desc_of[$rel]}}"
  fi
}
mkdir -p "$APP_DIR"
for rel in "${releases[@]}"; do
  name="MATLAB $rel"
  [[ -n "${prerelease[$rel]:-}" ]] && name="$name (Prerelease)"
  cat >"$APP_DIR/matlab${rel#R}.desktop" <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Terminal=false
Exec=${root_of[$rel]}/bin/matlab -desktop -useStartupFolderPref
Name=$name
Icon=${root_of[$rel]}/bin/glnxa64/cef_resources/matlab_icon.png
Comment=Technical Computing Software
Categories=Development;Math;Science
StartupNotify=true
StartupWMClass=$(wm_class "$rel")
EOF
done
for f in "$APP_DIR"/matlab20[0-9][0-9][ab].desktop; do   # releases since removed
  [[ -f "$f" ]] || continue
  exe="$(sed -n 's/^Exec=\([^ ]*\).*/\1/p' "$f")"
  [[ -x "$exe" ]] || { rm -f "$f"; say "Removed stale $f"; }
done
command -v update-desktop-database >/dev/null && update-desktop-database "$APP_DIR" 2>/dev/null || true

# --- Claude Code MCP servers -------------------------------------------------------
# Opt-in per release, to keep Claude's tool list short.
mcp_done=0
if ! command -v jq >/dev/null; then
  say "Skipped MCP servers: jq is not installed"
elif [[ ! -f "$CLAUDE_JSON" ]] || ! jq -e '.mcpServers.matlab.command' "$CLAUDE_JSON" >/dev/null; then
  say "Skipped MCP servers: no \`matlab\` server in $CLAUDE_JSON (run the MathWorks installer first)"
else
  want="$(for rel in "${releases[@]}"; do
            has_mcp "$rel" || continue
            jq -n --arg n "matlab-$(lower "$rel")" --arg r "${root_of[$rel]}" '{name:$n, root:$r}'
          done | jq -s .)"
  tmp="$(mktemp "$CLAUDE_JSON.XXXXXX")"
  jq --argjson want "$want" --arg droot "${root_of[$default]}" '
    def pinned($root): ["--matlab-root=" + $root] + (.args // [] | map(select(startswith("--matlab-root") | not)));
    (.mcpServers.matlab) as $base
    | (.mcpServers | keys) as $had
    | ($want | map(.name)) as $names
    | ($had | map(select(test("^matlab-r20[0-9]{2}[ab]$"))) - $names) as $gone
    # drop version servers no longer wanted, and their entries in the off lists
    | .mcpServers |= with_entries(select(.key as $k | $gone | index($k) | not))
    | if ($gone | length) > 0 and has("projects") then
        .projects |= map_values(if .disabledMcpServers then .disabledMcpServers -= $gone else . end)
      else . end
    | reduce $want[] as $w (.; .mcpServers[$w.name] = {type: "stdio", command: $base.command, args: ($base | pinned($w.root))})
    | .mcpServers.matlab.args = ($base | pinned($droot))
    # newly added servers start off in every existing project
    | ($names - $had) as $new
    | if ($new | length) > 0 and has("projects") then
        .projects |= map_values(.disabledMcpServers = (((.disabledMcpServers // []) + $new) | unique))
      else . end
  ' "$CLAUDE_JSON" >"$tmp"
  chmod 600 "$tmp"
  mv "$tmp" "$CLAUDE_JSON"
  mcp_done=1
  say "MCP servers: matlab ($default)$(jq -r '.[].name' <<<"$want" | sed 's/^/, /' | tr -d '\n')"
fi

# --- What each server is for, for Claude ----------------------------------------------
mkdir -p "$(dirname "$RULES_FILE")"
{
  echo "# MATLAB releases on this machine"
  echo
  echo "Generated by ~/.apm/matlab-setup.sh. Rerun it after installing or removing a release."
  echo
  echo "- \`matlab\`: $default, the default. Use it unless told otherwise."
  for rel in "${releases[@]}"; do
    [[ "$rel" == "$default" ]] && continue
    if [[ -n "${prerelease[$rel]:-}" ]]; then
      what="prerelease, for testing upcoming changes"
    elif [[ "$rel" > "$default" ]]; then
      what="newer than the default"
    else
      what="older release, for checking backward compatibility"
    fi
    [[ "$rel" < "R2025a" ]] && what="$what. Some MathWorks agentic toolkit tools (Simulink in particular) need R2025a or later"
    has_mcp "$rel" || what="$what. Shell command only, no MCP server"
    echo "- \`matlab-$(lower "$rel")\`: $rel, $what."
  done
  if ((mcp_done)); then
    echo
    echo "The version-named MCP servers are off by default; the user turns them on with /mcp."
  fi
  echo "Shell commands: \`matlab\` and \`mex\` run $default; \`matlab-r20xxx\` runs that release."
} >"$RULES_FILE"
say "Wrote $RULES_FILE"
