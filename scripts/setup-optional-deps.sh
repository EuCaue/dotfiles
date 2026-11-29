#!/usr/bin/env bash

# Dynamic optional-dependency checklist. Interactive: fzf multi-select, all
# entries selected by default. Non-interactive: print guidance, install nothing.

set -euo pipefail

DOTFILES="${DOTFILES:-$HOME/dotfiles}"
OPCONFIG="$DOTFILES/dotconfig/opencode"

ENTRIES=(
  'bun|bun install|install'
  'ocuser|npm -g install open-computer-use@1.1.6|install'
  'playwright|npx --yes playwright@1.65.1 install chromium|install'
  'rtk|rtk plugin and binary|warn'
  'browse|browse MCP binary|warn'
  'shadcn|shadcn MCP (bunx on demand)|warn'
  'cave|caveman plugins/skills/agents|warn'
  'server|opencode server env files|warn'
)

warn_for() {
  case "$1" in
    bun)        echo "[warn] bun: install bun, then run 'bun install' in $OPCONFIG" ;;
    ocuser)     echo "[warn] open-computer-use MCP: npm -g install open-computer-use@1.1.6" ;;
    playwright) echo "[warn] playwright chromium: npx --yes playwright@1.65.1 install chromium (system libs may still need playwright install-deps)" ;;
    rtk)        echo "[warn] rtk: install the rtk plugin and its binary" ;;
    browse)     echo "[warn] browse MCP: install the browse binary" ;;
    shadcn)     echo "[warn] shadcn MCP: bunx fetches it on demand, nothing to install" ;;
    cave)       echo "[warn] caveman: install its plugins, skills and agents" ;;
    server)
      local f
      for f in server.env service.json; do
        [[ -f "$OPCONFIG/$f" ]] || echo "[warn] opencode server: missing $OPCONFIG/$f, create it before starting the server"
      done
      ;;
  esac
}

install_dep() {
  case "$1" in
    bun)
      local bun_bin
      if command -v bun >/dev/null 2>&1; then
        bun_bin=bun
      elif [[ -x "$HOME/.bun/bin/bun" ]]; then
        bun_bin="$HOME/.bun/bin/bun"
      else
        warn_for bun
        return
      fi
      ( cd "$OPCONFIG" && "$bun_bin" install )
      ;;
    ocuser)
      if command -v npm >/dev/null 2>&1; then
        npm -g install open-computer-use@1.1.6
      else
        warn_for ocuser
      fi
      ;;
    playwright)
      if command -v npx >/dev/null 2>&1; then
        npx --yes playwright@1.65.1 install chromium
      else
        warn_for playwright
      fi
      ;;
  esac
}

# No TTY: never prompt, never install; just show the guidance for every entry.
if [[ ! -t 0 ]]; then
  for line in "${ENTRIES[@]}"; do
    warn_for "${line%%|*}"
  done
  exit 0
fi

selected=()
while IFS= read -r line; do
  selected+=("$line")
done < <(printf '%s\n' "${ENTRIES[@]}" \
  | fzf --multi \
        --bind 'start:select-all' \
        --header 'Enter: confirm selection (all selected by default) | [warn] entries only print guidance')

for line in "${selected[@]}"; do
  id="${line%%|*}"
  action="${line##*|}"
  if [[ "$action" == install ]]; then
    install_dep "$id"
  else
    warn_for "$id"
  fi
done
