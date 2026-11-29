#!/usr/bin/env zsh
set -e
set -o pipefail

# === Defaults ===

# light
DEFAULT_CURSOR_LIGHT="Adwhite"
DEFAULT_CURSOR_SIZE_LIGHT=24
DEFAULT_BACKGROUND_LIGHT="$XDG_PICTURES_DIR/wallpapers/wallhaven-6k6g9q.png"
DEFAULT_BRIGHTNESS_LIGHT=45

# dark
DEFAULT_CURSOR_DARK="Adwaita"
DEFAULT_CURSOR_SIZE_DARK=24
DEFAULT_BACKGROUND_DARK="$XDG_PICTURES_DIR/wallpapers/wallhaven-qrlwql.png"

DEFAULT_BRIGHTNESS_DARK=70

# files
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/style-switch"
LOG_FILE="$HOME/.local/share/style-switch.log"
THEME_FILE="$STATE_DIR/theme"
FLAG_FILE="$STATE_DIR/has_run"

MODE="$1"

get_cursor_state_file() {
  local mode="$1"
  echo "$STATE_DIR/cursor-${mode}.env"
}

save_cursor_override_for_mode() {
  local mode="$1"
  local cursor="$2"
  local size="$3"
  local state_file

  state_file=$(get_cursor_state_file "$mode")
  mkdir -p "$STATE_DIR"
  printf 'STYLE_CURSOR_OVERRIDE=%q\nSTYLE_SIZE_OVERRIDE=%q\n' "$cursor" "$size" >"$state_file"
}

save_current_cursor_override() {
  local current_mode current_cursor current_size state_file

  current_mode=$(gsettings get org.gnome.desktop.interface color-scheme | grep -q "dark" && echo "dark" || echo "light")
  current_cursor=$(gsettings get org.gnome.desktop.interface cursor-theme | tr -d "'")
  current_size=$(gsettings get org.gnome.desktop.interface cursor-size)
  state_file=$(get_cursor_state_file "$current_mode")

  mkdir -p "$STATE_DIR"
  printf 'STYLE_CURSOR_OVERRIDE=%q\nSTYLE_SIZE_OVERRIDE=%q\n' "$current_cursor" "$current_size" >"$state_file"
}

if [[ "$MODE" == "--save-current-cursor" ]]; then
  save_current_cursor_override
  exit 0
fi

if [[ "$MODE" != "dark" && "$MODE" != "light" ]]; then
  echo "Usage: style <light|dark> [--cursor THEME] [--size NUM] [--brightness NUM] [--background PATH]" >&2
  exit 1
fi

mkdir -p "$STATE_DIR"
echo "$MODE" >"$THEME_FILE"

source "$HOME/dotfiles/dotconfig/zsh/exports.zsh"

if [ ! -f "$FLAG_FILE" ]; then
  touch "$FLAG_FILE"
  exit 0
fi

shift

while [[ $# -gt 0 ]]; do
  case "$1" in
  --cursor)
    CUSTOM_CURSOR="$2"
    shift 2
    ;;
  --size)
    CUSTOM_SIZE="$2"
    shift 2
    ;;
  --brightness)
    CUSTOM_BRIGHTNESS="$2"
    shift 2
    ;;
  --background)
    CUSTOM_BACKGROUND="$2"
    shift 2
    ;;
  *)
    echo "==> Unknown option: $1" >&2
    shift
    ;;
  esac
done

# === detect current gnome settings ===
CURRENT_MODE=$(gsettings get org.gnome.desktop.interface color-scheme | grep -q "dark" && echo "dark" || echo "light")
CURRENT_CURSOR=$(gsettings get org.gnome.desktop.interface cursor-theme | tr -d "'")
CURRENT_SIZE=$(gsettings get org.gnome.desktop.interface cursor-size)
CURRENT_BRIGHTNESS=$(ddcutil --display 1 getvcp 10 2>/dev/null | grep -o 'current value = *[0-9]*' | grep -o '[0-9]*$' || echo "unknown")
STATE_FILE=$(get_cursor_state_file "$MODE")

if [[ -f "$STATE_FILE" ]]; then
  source "$STATE_FILE"
fi

# apply defaults based on mode
if [[ "$MODE" == "dark" ]]; then
  CURSOR="${CUSTOM_CURSOR:-${STYLE_CURSOR_OVERRIDE:-$DEFAULT_CURSOR_DARK}}"
  SIZE="${CUSTOM_SIZE:-${STYLE_SIZE_OVERRIDE:-$DEFAULT_CURSOR_SIZE_DARK}}"
  BACKGROUND="${CUSTOM_BACKGROUND:-$DEFAULT_BACKGROUND_DARK}"
  BRIGHTNESS="${CUSTOM_BRIGHTNESS:-$DEFAULT_BRIGHTNESS_DARK}"
elif [[ "$MODE" == "light" ]]; then
  CURSOR="${CUSTOM_CURSOR:-${STYLE_CURSOR_OVERRIDE:-$DEFAULT_CURSOR_LIGHT}}"
  SIZE="${CUSTOM_SIZE:-${STYLE_SIZE_OVERRIDE:-$DEFAULT_CURSOR_SIZE_LIGHT}}"
  BACKGROUND="${CUSTOM_BACKGROUND:-$DEFAULT_BACKGROUND_LIGHT}"
  BRIGHTNESS="${CUSTOM_BRIGHTNESS:-$DEFAULT_BRIGHTNESS_LIGHT}"
else
  echo "Usage: style <light|dark> [--cursor THEME] [--size NUM] [--brightness NUM] [--background PATH]"
  exit 1
fi

if [[ -n "$CUSTOM_CURSOR" || -n "$CUSTOM_SIZE" ]]; then
  save_cursor_override_for_mode "$MODE" "$CURSOR" "$SIZE"
fi

log() {
  local timestamp="$(date '+%Y-%m-%d %H:%M:%S')"
  echo "[$timestamp] $@" >>"$LOG_FILE"
}

# write log comparing old/new
log "Mode: $CURRENT_MODE → $MODE"
log "Cursor: $CURRENT_CURSOR → $CURSOR"
log "Cursor Size: $CURRENT_SIZE → $SIZE"
# --background is still not applied (see the commented picture-uri lines); don't log it as applied
log "Brightness: ${CURRENT_BRIGHTNESS}% → ${BRIGHTNESS}%"
log "-----------------------------------------------------------"

source "$HOME/dotfiles/dotconfig/zsh/alias.zsh"
if [[ "$MODE" == "dark" ]]; then
  echo "🌙 Switching to dark mode..."
  gsettings set org.gnome.desktop.interface color-scheme "'prefer-dark'"
  gsettings set org.gnome.desktop.interface gtk-theme "'adw-gtk3-dark'"
  set-cursor-theme "$CURSOR"
  set-cursor-size "$SIZE"
  # gsettings set org.gnome.desktop.background picture-uri-dark "file://$BACKGROUND"
  sed -i 's/^opt\.background = "light"$/opt.background = "dark"/' "$HOME/.config/nvim/lua/user/core/options.lua"
  sed -i "s/^palette = 'adwaita_light'\$/palette = 'adwaita_dark'/" "$HOME/dotfiles/dotconfig/starship.toml"
  cp "$HOME/dotfiles/dotconfig/kitty/themes/adwaita-dark.conf" "$HOME/dotfiles/dotconfig/kitty/theme.conf"
  pkill -USR1 -x kitty 2>/dev/null || true
  if command -v ddcutil >/dev/null 2>&1; then ddcutil --display 1 setvcp 10 "${BRIGHTNESS}" || true; fi
  notify-send "Dark mode activated" || true
else
  echo "☀️  Switching to light mode..."
  gsettings set org.gnome.desktop.interface color-scheme "'prefer-light'"
  gsettings set org.gnome.desktop.interface gtk-theme "'adw-gtk3'"
  set-cursor-theme "$CURSOR"
  set-cursor-size "$SIZE"
  # gsettings set org.gnome.desktop.background picture-uri "file://$BACKGROUND"
  sed -i 's/^opt\.background = "dark"$/opt.background = "light"/' "$HOME/.config/nvim/lua/user/core/options.lua"
  sed -i "s/^palette = 'adwaita_dark'\$/palette = 'adwaita_light'/" "$HOME/dotfiles/dotconfig/starship.toml"
  cp "$HOME/dotfiles/dotconfig/kitty/themes/adwaita-light.conf" "$HOME/dotfiles/dotconfig/kitty/theme.conf"
  pkill -USR1 -x kitty 2>/dev/null || true
  if command -v ddcutil >/dev/null 2>&1; then ddcutil --display 1 setvcp 10 "${BRIGHTNESS}" || true; fi
  notify-send "Light mode activated" || true
fi

if command -v tmux >/dev/null; then
  # tmux 3.8+ cacheia o tema detectado no start; força o modo atual
  tmux set-option -g theme "$MODE" 2>/dev/null || true
  tmux set-environment -g FZF_DEFAULT_OPTS "${FZF_DEFAULT_OPTS:-}" || true
  tmux set-environment -g BAT_THEME "${BAT_THEME:-}" || true

  { tmux list-clients -F '#{client_tty}' 2>/dev/null || true; } |
    while read -r client; do
      tmux refresh-client -t "$client" -S 2>/dev/null || true
    done

  { tmux list-panes -a -F '#{session_name}:#{window_index}.#{pane_index} #{pane_current_command}' 2>/dev/null || true; } |
    while read -r entry; do
      pane="${entry%% *}"
      cmd="${entry##* }"

      # only target zsh or bash panes that are idle shells
      if [[ "$cmd" =~ ^(zsh|bash|sh|fish)$ ]]; then
        tmux send-keys -t "$pane" C-x
        sleep 0.5
      fi
    done
fi

log "✅ Mode set successfully!"
