# Source from ~/.bashrc:  [ -f ~/.apm/apm-guard.sh ] && . ~/.apm/apm-guard.sh
#
# Inside ~/.apm, `apm install`/`update`/... without -g treats this folder as a
# *project*: it deploys stray copies into ~/.apm/.claude, .agents, .github, and
# fails on the native plugin. This wrapper refuses those commands unless -g is given.
apm() {
  case "$PWD/" in
    "$HOME/.apm/"*)
      case "${1:-}" in
        install|update|uninstall|outdated|lock|compile)
          local a
          for a in "$@"; do
            [[ "$a" == "-g" || "$a" == "--global" ]] && { command apm "$@"; return; }
          done
          echo "apm-guard: in ~/.apm, run 'apm $1 -g ...' (user scope). Without -g apm treats this folder as a project." >&2
          return 2
          ;;
      esac
      ;;
  esac
  command apm "$@"
}
