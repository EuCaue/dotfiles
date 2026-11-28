#!/usr/bin/env bash
set -Eeuo pipefail

DOTFILES="${DOTFILES:-$HOME/dotfiles}"
FONT_DIR="$DOTFILES/dotconfig/fontconfig"
ZED_SETTINGS="$DOTFILES/dotconfig/zed/settings.json"
DEFAULT_MONO_FONT="Adwaita Mono"
DEFAULT_MONO_FONT_SIZE="11"

# Live preview inside fzf: only changes the terminal font, without saving fontconfig/Zed.
# Off by default; ctrl-t toggles it and focus applies only when it's on.
ACTION="${1:-}"
case "$ACTION" in
  --live-reset|--live-keep|--live-set|--live-once|--live-toggle|--live-apply)
    if [ -n "${SET_MONO_FONT_TERM:-}" ]; then
      live_term="$SET_MONO_FONT_TERM"
    elif [[ "${TERM:-}" == xterm-ghostty || -n "${GHOSTTY_RESOURCES_DIR:-}" ]]; then
      live_term="ghostty"
    elif [[ "${TERM:-}" == xterm-kitty || -n "${KITTY_WINDOW_ID:-}" ]]; then
      live_term="kitty"
    else
      live_term=""
    fi

    state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/style-switch"
    on_file="$state_dir/mono-font-live.on"
    bak_file="$state_dir/mono-font-live-${live_term}.conf.bak"

    live_config() {
      case "$live_term" in
        kitty) printf '%s\n' "$HOME/.config/kitty/kitty.conf" ;;
        ghostty) printf '%s\n' "$HOME/.config/ghostty/config" ;;
        *) return 1 ;;
      esac
    }

    live_reload() {
      if [ "$live_term" = ghostty ] && command -v wtype >/dev/null 2>&1; then
        wtype -M ctrl -M shift r >/dev/null 2>&1 || true
      fi
    }

    live_write() {
      local cfg src font="$1"
      cfg="$(live_config)" || return 0
      src="$(mktemp)"
      cp "$cfg" "$src"
      case "$live_term" in
        kitty)
          awk -v f="$font" '/^[[:space:]]*font_family[[:space:]]+/ { print "font_family " f; found=1; next } { print }' "$src" >"$cfg"
          ;;
        ghostty)
          awk -v f="$font" '/^[[:space:]]*font-family[[:space:]]*=/ && !found { print "font-family=" f; found=1; next } { print }' "$src" >"$cfg"
          ;;
      esac
      rm -f "$src"
      live_reload
    }

    live_restore() {
      [ -f "$bak_file" ] || return 0
      cp "$bak_file" "$(live_config)" || return 0
      live_reload
      rm -f "$bak_file"
    }

    case "$ACTION" in
      --live-reset)
        live_restore
        rm -f "$on_file"
        exit 0
        ;;
      --live-keep)
        # confirm the selection: keep the font currently in the terminal, just clear the state
        rm -f "$on_file" "$bak_file"
        exit 0
        ;;
      --live-set)
        [ -z "$live_term" ] && exit 0
        [ -z "${2:-}" ] && exit 0
        live_write "$2"
        exit 0
        ;;
      --live-once)
        # apply only the highlighted one, without enabling live mode; keep a backup for Esc to restore
        [ -z "$live_term" ] && exit 0
        [ -z "${2:-}" ] && exit 0
        mkdir -p "$state_dir"
        [ -f "$bak_file" ] || cp "$(live_config)" "$bak_file"
        live_write "$2"
        exit 0
        ;;
      --live-toggle)
        [ -z "$live_term" ] && exit 0
        [ -z "${2:-}" ] && exit 0
        if [ -f "$on_file" ]; then
          live_restore
          rm -f "$on_file"
        else
          mkdir -p "$state_dir"
          [ -f "$bak_file" ] || cp "$(live_config)" "$bak_file"
          : >"$on_file"
          live_write "$2"
        fi
        exit 0
        ;;
      --live-apply)
        [ -f "$on_file" ] || exit 0
        [ -n "${2:-}" ] || exit 0
        live_write "$2"
        exit 0
        ;;
    esac
    ;;
esac

new_mono_font="${1:-}"

if [ -z "$new_mono_font" ]; then
  echo "Usage: set-mono-font.sh 'Font Name'"
  exit 1
fi

current_gsettings_font="$(gsettings get org.gnome.desktop.interface monospace-font-name | tr -d "'")"
current_font_size="$(printf '%s\n' "$current_gsettings_font" | grep -oE '[0-9]+$' || true)"
[ -z "$current_font_size" ] && current_font_size="$DEFAULT_MONO_FONT_SIZE"

mono_font_config="$FONT_DIR/99-custom-fonts.conf"
current_mono_font="$(
  awk '
    /<match target="pattern">/ { in_match=1; wants=0; in_edit=0 }
    in_match && /<string>(mono|monospace)<\/string>/ { wants=1 }
    wants && /<edit name="family" mode="assign" binding="strong">/ { in_edit=1; next }
    in_edit && match($0, /<string>([^<]+)<\/string>/, match_data) { print match_data[1]; exit }
    /<\/match>/ { in_match=0; wants=0; in_edit=0 }
  ' "$mono_font_config"
)"

if [ -z "$current_mono_font" ]; then
  echo "Could not read current mono font from $mono_font_config" >&2
  exit 1
fi

echo
echo "=============================================================="
echo "==> Mono font change: ${current_mono_font} -> ${new_mono_font}"
echo "=============================================================="
echo

sudo -v

escaped_new_mono_font="$(printf '%s\n' "$new_mono_font" | sed 's/[&|\/]/\\&/g')"
escaped_current_mono_font="$(printf '%s\n' "$current_mono_font" | sed 's/[&|\/]/\\&/g')"

cd "$FONT_DIR"

for file in 99*conf; do
  sed -i "/<edit name=\"family\" mode=\"assign\" binding=\"same\">/,/<\/edit>/ s|<string>${escaped_current_mono_font}</string>|<string>${escaped_new_mono_font}</string>|" "$file"
  sed -i "/<edit name=\"family\" mode=\"assign\" binding=\"strong\">/,/<\/edit>/ s|<string>${escaped_current_mono_font}</string>|<string>${escaped_new_mono_font}</string>|" "$file"
done

if [ -f "$ZED_SETTINGS" ]; then
  sed -i "s|\(\"buffer_font_family\"[[:space:]]*:[[:space:]]*\"\)[^\"]*\"|\1${escaped_new_mono_font}\"|" "$ZED_SETTINGS"
  sed -i "/\"terminal\"[[:space:]]*:[[:space:]]*{/,/^[[:space:]]*}/ s|\(\"font_family\"[[:space:]]*:[[:space:]]*\"\)[^\"]*\"|\1${escaped_new_mono_font}\"|" "$ZED_SETTINGS"
fi

gsettings set org.gnome.desktop.interface monospace-font-name "${new_mono_font} ${current_font_size}"

if command -v kwriteconfig5 >/dev/null 2>&1; then
  kwriteconfig5 --file kdeglobals --group General --key fixed "${new_mono_font},${current_font_size},-1,5,50,0,0,0,0,0"
fi

"$DOTFILES/scripts/setup-fonts.sh"
