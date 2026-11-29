#!/usr/bin/env bash
set -e

DOTFILES_DIR="$HOME/dotfiles/"
SCRIPTS_DIR="$DOTFILES_DIR/scripts"

state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/style-switch"
mkdir -p "$state_dir"
[ -f "$state_dir/theme" ] || echo dark > "$state_dir/theme"

BOLD="\e[1m"
GREEN="\033[0;32m"
RED="\033[0;31m"
NC="\033[0m"

run() {
  local script="$1"

  echo
  echo -e "${BOLD}==> Running ${script}${NC}"

  if [ ! -x "$SCRIPTS_DIR/$script" ]; then
    echo -e "${RED}Script not found or not executable:${NC} $script"
    exit 1
  fi

  "$SCRIPTS_DIR/$script"
}

echo -e "${GREEN}==> Starting dotfiles setup${NC}"

run setup-packages.sh
run setup-sudoers.sh
run setup-links.sh

tpm_bin="$HOME/.config/tmux/plugins/tpm/bin/install_plugins"
if [ -x "$tpm_bin" ]; then
  export TMUX_PLUGIN_MANAGER_PATH="$HOME/.config/tmux/plugins/"
  if ! "$tpm_bin"; then
    echo -e "${RED}Warning:${NC} tmux plugin install failed; continuing anyway"
  fi
else
  echo -e "${RED}Warning:${NC} tmux plugin manager not found; skipping plugin install"
fi

run setup-keyboard.sh
run setup-gnome.sh
run setup-gnome-shortcuts.sh
run setup-fonts.sh
run setup-browser-policies.sh

systemctl --user disable --now brightness.service brightness.timer 2>/dev/null || true

run setup-agents.sh

if [ -t 0 ] && [ -x "$SCRIPTS_DIR/setup-optional-deps.sh" ]; then
  run setup-optional-deps.sh
else
  echo -e "${RED}Warning:${NC} optional dependencies skipped (no TTY or script missing)"
fi

echo
echo -e "${GREEN}==> Setup completed successfully${NC}"

echo
echo "A logout or reboot may be required for some changes to take effect"
