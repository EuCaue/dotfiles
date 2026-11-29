#!/usr/bin/env bash
set -e

DOTFILES_DIR="$HOME/dotfiles/dotconfig"
CONFIG_DIR="$HOME/.config"

link_dir() {
  local src="$DOTFILES_DIR/$1"
  local dest="$CONFIG_DIR/$1"
  local force="${2:-}"

  if [ -n "$force" ]; then
    echo "Linking $1"
    ln -sfnT "$src" "$dest"
    return
  fi

  if [ -e "$dest" ] || [ -L "$dest" ]; then
    echo "Already exists, skipping: $dest"
    return
  fi

  echo "Linking $1"
  ln -s "$src" "$dest"
}

link_file() {
  local src="$DOTFILES_DIR/$1"
  local dest="$2"
  local force="${3:-}"

  if [ -n "$force" ]; then
    echo "Linking $(basename "$dest")"
    ln -sfnT "$src" "$dest"
    return
  fi

  if [ -e "$dest" ] || [ -L "$dest" ]; then
    echo "Already exists, skipping: $dest"
    return
  fi

  echo "Linking $(basename "$dest")"
  ln -s "$src" "$dest"
}

echo
echo "==> Systemd user units"

SYSTEMD_SRC="$DOTFILES_DIR/systemd/user"
SYSTEMD_DEST="$HOME/.config/systemd/user"

mkdir -p "$SYSTEMD_DEST"

for unit in "$SYSTEMD_SRC"/*; do
  name="$(basename "$unit")"
  link_file "systemd/user/$name" "$SYSTEMD_DEST/$name" force
done

systemctl --user daemon-reload || true
systemctl --user enable --now limpante.timer || true

echo
echo "==> Apps in .config"

link_dir ghostty
link_dir kitty

# kitty generated files: ignored by git, so style.sh and the font preview never dirty the repo
# seed them from the current settings instead of hardcoded names
palette="$(awk -F"'" '/^palette[[:space:]]*=/ { gsub(/_/, "-", $2); print $2; exit }' "$DOTFILES_DIR/starship.toml" 2>/dev/null || true)"
theme_src="$DOTFILES_DIR/kitty/themes/${palette}.conf"
if [ ! -f "$theme_src" ]; then
  theme_src="$(find "$DOTFILES_DIR/kitty/themes" -maxdepth 1 -name '*.conf' -print -quit 2>/dev/null)"
fi
if [ -n "$theme_src" ] && [ ! -f "$DOTFILES_DIR/kitty/theme.conf" ]; then
  cp "$theme_src" "$DOTFILES_DIR/kitty/theme.conf"
fi

font="$(gsettings get org.gnome.desktop.interface monospace-font-name 2>/dev/null || true)"
font="${font//\'/}"
font="${font% [0-9]*}"
[ -n "$font" ] || font="$(fc-match --format='%{family}\n' monospace 2>/dev/null | head -1)"
if [ -n "$font" ] && [ ! -f "$DOTFILES_DIR/kitty/font-live.conf" ]; then
  printf 'font_family %s\n' "$font" >"$DOTFILES_DIR/kitty/font-live.conf"
fi

link_dir nvim
link_dir tmux
link_dir yazi
link_dir zsh
link_dir tmuxp
link_dir zed
link_dir opencode
link_dir lazygit

echo
echo "==> Tmux resurrect seed"

RESURRECT_DIR="$HOME/.local/share/tmux/resurrect"
RESURRECT_SEED="$DOTFILES_DIR/tmux/resurrect/tmux_resurrect_20261129T004605.txt"
RESURRECT_LAST="$RESURRECT_DIR/last"

mkdir -p "$RESURRECT_DIR"

# Never overwrite a snapshot the user already has
seeded=false
if [ -z "$(find "$RESURRECT_DIR" -maxdepth 1 -name 'tmux_resurrect_*.txt' -print -quit 2>/dev/null)" ]; then
  cp "$RESURRECT_SEED" "$RESURRECT_DIR/"
  seeded=true
fi

if [ ! -L "$RESURRECT_LAST" ] || [ ! -e "$RESURRECT_LAST" ]; then
  target="$(basename "$RESURRECT_SEED")"
  if [ "$seeded" != true ]; then
    target="$(find "$RESURRECT_DIR" -maxdepth 1 -name 'tmux_resurrect_*.txt' -printf '%T@ %f\n' 2>/dev/null | sort -rn | head -1 | cut -d' ' -f2-)"
  fi
  [ -n "$target" ] && ln -sfn "$target" "$RESURRECT_LAST"
fi

echo
echo "==> Starship"
link_file starship.toml "$CONFIG_DIR/starship.toml"

echo
echo "==> Git"
link_file gitconfig "$HOME/.gitconfig"

echo
echo "==> Zap"

if [ ! -d "$HOME/.local/share/zap" ]; then
  zsh <(curl -s https://raw.githubusercontent.com/zap-zsh/zap/master/install.zsh) --branch release-v1 --keep
  echo "==> Zap Installed"
fi

echo
echo "==> Linking completed"
