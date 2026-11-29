#!/usr/bin/env zsh

# quick config files
alias gfg='nvim ~/.config/ghostty/config'
alias cfg='cd ~/.config/zsh/ && nvim ~/.config/zsh/.zshrc && cd -'
alias nfg='cd ~/.config/nvim/ && nvim ~/.config/nvim/init.lua && cd -'
alias tfg='cd ~/.config/tmux/ && nvim ~/.config/tmux/tmux.conf && cd -'
alias eh='sudoedit /etc/hosts'
alias disable_keyboard="sudo evtest"

# clear
alias c="clear"
alias cl="cd && c"

# git
alias g="git"
alias gg="gitu"
alias lg="lazygit -sm normal branch"

# better ls
if command -v eza >/dev/null 2>&1; then
  alias la='eza -l -a -g --icons -h --group-directories-first --sort modified --reverse --hyperlink=auto'
  alias ls='eza -l -g --icons -h --group-directories-first --sort modified --reverse --hyperlink=auto'
elif command -v exa >/dev/null 2>&1; then
  alias la='exa -l -a -g --icons -h --group-directories-first --sort modified --reverse --hyperlink=auto'
  alias ls='exa -l -g --icons -h --group-directories-first --sort modified --reverse --hyperlink=auto'
elif command -v lsd >/dev/null 2>&1; then
  alias ls='lsd -lh --icon=always --color=auto --group-dirs=first --header --size=short --date=+"%-d %b %H:%M" -X'
  alias la='lsd -lh --all --icon=always --color=auto --group-dirs=first --header --size=short --date=+"%-d %b %H:%M" -X'
fi
alias lc="ls | wc -l"
alias lll='ls'
alias yy="yazi"

# better rm
if command -v trash >/dev/null 2>&1; then
  alias rl='trash list'
  alias rm='trash put'
  alias rr='trash restore'
fi

# system
alias nocow="chattr +C "
alias get-folder-size="du -csh"
alias update-grub="sudo grub2-mkconfig -o /etc/grub2.cfg && sudo grub2-mkconfig -o /etc/grub2-efi.cfg"
alias ls-font='fc-list --format="%{family}\\n" | cut -d , -f 1 | sort | uniq | fzf'

function set-ghostty-font() {
  if command -v ghostty >/dev/null 2>&1; then
    local cfg="$HOME/.config/ghostty/config"
    local current="$(ghostty +show-config | rg "font-family" | awk -F= '{print $2}' | head -n 1 | xargs)"
    local new="$(ls-font)"
    local B="\033[1m" R="\033[0m"
    [ -n "$new" ] && sed -i "s|font-family=$current|font-family=$new|" "$cfg"
    printf 'Current font: %s\nNew Font: %s\n' "$current" "$new"
    printf '%sAvailable Weights%s\n' "$B" "$R"
    check-font-weight
    check-font-features
    echo ""
  else
    echo "ghostty not found in PATH: $PATH"
  fi
}

function get-theme() {
  local B="\033[1m"
  local R="\033[0m"
  local C1="\033[36m"
  local C2="\033[35m"
  local C3="\033[32m"
  local C4="\033[33m"

  local theme size
  theme="$(gsettings get org.gnome.desktop.interface cursor-theme 2>/dev/null | tr -d "'")"
  size="$(gsettings get org.gnome.desktop.interface cursor-size 2>/dev/null | tr -d "'")"

  local current_ghostty_font="n/a"
  local current_ghostty_font_size="n/a"
  if command -v ghostty >/dev/null 2>&1; then
    local ghostty_config
    ghostty_config="$(ghostty +show-config 2>/dev/null)"
    current_ghostty_font="$(printf '%s\n' "$ghostty_config" | awk -F= '/font-family[[:space:]]*=/ { gsub(/^[[:space:]]+|[[:space:]]+$/, "", $2); print $2; exit }')"
    current_ghostty_font_size="$(printf '%s\n' "$ghostty_config" | awk -F= '/font-size[[:space:]]*=/ { gsub(/^[[:space:]]+|[[:space:]]+$/, "", $2); print $2; exit }')"
    [[ -z "$current_ghostty_font" ]] && current_ghostty_font="n/a"
    [[ -z "$current_ghostty_font_size" ]] && current_ghostty_font_size="n/a"
  fi

  local current_kitty_font=""
  local current_kitty_font_size=""
  if command -v kitty >/dev/null 2>&1; then
    local kitty_info
    kitty_info="$(kitty +runpy 'import os; from kitty.config import load_config; o = load_config(os.path.expanduser("~/.config/kitty/kitty.conf")); print(o.font_family); print(o.font_size)' 2>/dev/null)"
    if [[ -n "$kitty_info" ]]; then
      current_kitty_font="${kitty_info%%$'\n'*}"
      current_kitty_font_size="${kitty_info##*$'\n'}"
    fi
  fi

  local fc_font_sans fc_font_mono gsettings_font_sans gsettings_font_mono
  fc_font_sans="$(fc-match --format="%{family}\n" 'sans-serif' 2>/dev/null || printf 'n/a\n')"
  fc_font_mono="$(fc-match --format="%{family}\n" 'monospace' 2>/dev/null || printf 'n/a\n')"
  gsettings_font_sans="$(gsettings get org.gnome.desktop.interface font-name 2>/dev/null || printf 'n/a\n')"
  gsettings_font_mono="$(gsettings get org.gnome.desktop.interface monospace-font-name 2>/dev/null || printf 'n/a\n')"

  echo ""
  echo "${B}${C1}Cursor${R}"
  printf '  %-16s %s\n' 'Size:' "$size" 'Theme:' "$theme"
  echo ""
  echo "${B}${C2}System Fonts${R}"
  printf '  %-16s %s\n' 'Sans (fc):' "$fc_font_sans" 'Mono (fc):' "$fc_font_mono"
  printf '  %-16s %s\n' 'Sans (GNOME):' "$gsettings_font_sans" 'Mono (GNOME):' "$gsettings_font_mono"
  echo ""
  echo "${B}${C3}Ghostty${R}"
  printf '  %-16s %s\n' 'Font:' "$current_ghostty_font" 'Font Size:' "$current_ghostty_font_size"
  echo ""
  echo "${B}${C4}Kitty${R}"
  printf '  %-16s %s\n' 'Font:' "$current_kitty_font" 'Font Size:' "$current_kitty_font_size"
  echo ""
  echo "${B}Available Weights${R}"
  check-font-weight
  echo ""
  echo "${B}Available Font Features${R}"
  check-font-features
}

function install-custom-font() {
  local TARGET_DIR="$HOME/.local/share/fonts/"
  echo "\033[1mFONTS: $@\033[0m"

  for font in "$@"; do
    if [[ -e "$font" ]]; then
      mv "$font" "$TARGET_DIR"
      echo "Installed $font to $TARGET_DIR"
    else
      echo "Provide a valid font path: $font"
    fi
    fc-cache -rfv
  done
}

function install-custom-theme() {
  TARGET_DIR="/usr/share/icons/"
  echo "\033[1mTHEMES: $@\033[0m"
  for theme in "$@"; do
    if [[ -e "$theme" ]]; then
      sudo mv "$theme" "$TARGET_DIR"
      echo "Installed $theme to $TARGET_DIR"
    else
      echo "Provide a valid cursor/icon folder/path: $theme"
    fi
  done
}
install-custom-bin() {
  TARGET_DIR="$HOME/.local/bin"
  mkdir -p "$TARGET_DIR"
  echo -e "\033[1mBINARIES: $@\033[0m"
  for bin in "$@"; do
    if [[ -e "$bin" ]]; then
      if [[ -f "$bin" ]]; then
        cp "$bin" "$TARGET_DIR/"
        chmod +x "$TARGET_DIR/$(basename "$bin")"
        echo "Installed $(basename "$bin") to $TARGET_DIR"
      else
        echo "Skipping (not a file): $bin"
      fi
    else
      echo "Provide a valid file path: $bin"
    fi
  done
}

set-mono-font() {
  local script="$DOTFILES/scripts/setup-mono-font.sh"
  local new_font="${1:-}"

  if [[ -n "$new_font" ]]; then
    "$script" "$new_font"
    return
  fi

  # live preview starts off; ctrl-t toggles it while browsing
  "$script" --live-reset >/dev/null 2>&1
  new_font="$(
    fc-list --format='%{family}\n' |
      cut -d, -f1 |
      sed '/^[[:space:]]*$/d' |
      sort -u |
      fzf \
        --header='ctrl-t = live on/off | alt-t = aplica so a destacada | Enter = aplica | Esc = cancela' \
        --bind="ctrl-t:execute-silent($script --live-toggle {})" \
        --bind="alt-t:execute-silent($script --live-once {})" \
        --bind="focus:execute-silent($script --live-apply {})" \
        --preview-window=hidden \
        --height=70% \
        --prompt='fonte> '
  )"
  local rc=$?
  if [[ $rc -eq 0 && -n "$new_font" ]]; then
    "$script" --live-set "$new_font" >/dev/null 2>&1
    "$script" --live-keep >/dev/null 2>&1
  else
    "$script" --live-reset >/dev/null 2>&1
    return $rc
  fi
  "$script" "$new_font"
}

set-cursor-theme() {
  local CURSOR_THEME="$1"
  local TARGET_MODE="$2"
  [[ -z "$CURSOR_THEME" ]] && echo "Usage: set-cursor-theme <theme-name> [dark|light]" >&2 && return 1

  if [[ -n "$TARGET_MODE" ]]; then
    TARGET_MODE="${TARGET_MODE:l}"
    if [[ "$TARGET_MODE" != "dark" && "$TARGET_MODE" != "light" ]]; then
      echo "Usage: set-cursor-theme <theme-name> [dark|light]" >&2
      echo "Error: second argument must be 'dark' or 'light' (got '$2')" >&2
      return 1
    fi
    local STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/style-switch"
    local state_file="$STATE_DIR/cursor-${TARGET_MODE}.env"
    mkdir -p "$STATE_DIR"
    local existing_size=""
    if [[ -f "$state_file" ]]; then
      source "$state_file"
      existing_size="$STYLE_SIZE_OVERRIDE"
    fi
    if [[ -z "$existing_size" ]]; then
      existing_size=$(gsettings get org.gnome.desktop.interface cursor-size 2>/dev/null | tr -d "'" || echo "24")
      [[ -z "$existing_size" ]] && existing_size="24"
    fi
    printf 'STYLE_CURSOR_OVERRIDE=%q\nSTYLE_SIZE_OVERRIDE=%q\n' "$CURSOR_THEME" "$existing_size" >"$state_file"
    echo "Saved cursor theme '$CURSOR_THEME' for '$TARGET_MODE' mode (in $state_file). Switch with: style.sh $TARGET_MODE"
    return 0
  fi

  local THEME_DIR="$HOME/.local/share/icons/default"
  local THEME_FILE="$THEME_DIR/index.theme"
  local prev="$(get-cursor-theme)"

  echo "Changing from cursor theme '$prev' to '$CURSOR_THEME'"

  mkdir -p "$THEME_DIR"

  if [[ ! -f "$THEME_FILE" ]]; then
    cat >"$THEME_FILE" <<EOF
[Icon Theme]
Name=Default
Inherits=$CURSOR_THEME
EOF
  else
    if grep -q "^Inherits=" "$THEME_FILE"; then
      sed -i "s/^Inherits=.*/Inherits=$CURSOR_THEME/" "$THEME_FILE"
    else
      echo "Inherits=$CURSOR_THEME" >>"$THEME_FILE"
    fi
  fi

  export XCURSOR_THEME="$CURSOR_THEME"
  gsettings set org.gnome.desktop.interface cursor-theme "$CURSOR_THEME"
  "$DOTFILES/scripts/style.sh" --save-current-cursor

  if command -v flatpak >/dev/null 2>&1; then
    flatpak override --user --env=XCURSOR_THEME="$CURSOR_THEME"
  fi
}

function set-cursor-size() {
  local CURSOR_SIZE="$1"
  [[ -z "$CURSOR_SIZE" ]] && echo "Usage: set-cursor-size <size>" >&2 && return 1
  local prev="$(get-cursor-size)"

  echo "Changing from cursor size $prev to $CURSOR_SIZE"
  export XCURSOR_SIZE="$CURSOR_SIZE"
  gsettings set org.gnome.desktop.interface cursor-size "$CURSOR_SIZE"
  "$DOTFILES/scripts/style.sh" --save-current-cursor

  if command -v flatpak >/dev/null 2>&1; then
    flatpak override --user --env=XCURSOR_SIZE="$CURSOR_SIZE"
  fi
}

function get-cursor() {
  echo "$(get-cursor-theme) $(get-cursor-size)"
}

function update-cursor() {
  cursor_data=$(get-cursor)
  echo "$cursor_data"
  size=${cursor_data##* }
  theme=${cursor_data% $size}
  set-cursor-theme "$theme"
  set-cursor-size "$size"
}
alias get-cursor-theme='gsettings get org.gnome.desktop.interface cursor-theme'
alias get-cursor-size='gsettings get org.gnome.desktop.interface cursor-size'
alias check-font-weight='printf "\033[1mbold\033[0m\n\033[3mitalic\033[0m\n\033[4munderline\033[0m\n\033[9mstrikethrough\033[0m\n\033[31mHello World\033[0m\n"'
alias test-font-weight='check-font-weight'
function check-font-features() {
  echo "Common ligatures:"
  echo "==  !=  >=  <=  ===  ->  <-  =>  /*  */  ||  &&"
  echo
  echo "Special glyphs test:"
  echo "† ‡ • · … « » → ← ↑ ↓"
  echo
  echo "Monospace alignment test:"
  printf "1   | line\n"
  printf "22  | line\n"
  printf "333 | line\n"
}

function timer() {
  notify-send -u normal \
    -i "/usr/share/icons/Adwaita/symbolic/categories/emoji-recent-symbolic.svg" \
    --app-name="Countdown" \
    "Countdown for $2" \
    "Countdown: $1"

  countdown "$1"

  notify-send -u normal \
    -i "/usr/share/icons/Adwaita/symbolic/categories/emoji-recent-symbolic.svg" \
    --app-name="Countdown" \
    "Countdown for $2" \
    "Countdown of $1 has been passed! =D"
}

function y() {
  local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
  yazi "$@" --cwd-file="$tmp"
  if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
    builtin cd -- "$cwd"
  fi
  rm -f -- "$tmp"
}

# nvim
alias vi='nvim'
alias vim='nvim'
alias v='nvim'
alias vv="nvim ."
alias :q="exit"
alias :wq="exit"

# toggle file executable
mx() {
  for file in "$@"; do
    if [[ -x "$file" ]]; then
      chmod -x "$file"
    else
      chmod +x "$file"
    fi
  done
}

# extract files
x() {
  for archive in "$@"; do
    if [ -f "$archive" ]; then
      case $archive in
      *.tar.bz2) tar xvjf $archive ;;
      *.tar.gz) tar xvzf $archive ;;
      *.bz2) bunzip2 $archive ;;
      *.rar) rar x $archive ;;
      *.gz) gunzip $archive ;;
      *.tar) tar xvf $archive ;;
      *.tbz2) tar xvjf $archive ;;
      *.tgz) tar xvzf $archive ;;
      *.txz) tar xvzf $archive ;;
      *.zip) unzip $archive ;;
      *.Z) uncompress $archive ;;
      *.7z) 7z x $archive ;;
      *) echo "don't know how to extract '$archive'..." ;;
      esac
    else
      echo "'$archive' is not a valid file!"
    fi
  done
}

# tree with exa
t() {
  if [ $(command -v eza) ]; then
    dir=${1:(pwd)}
    echo $dir
    eza -l -a -g --icons --tree "${@:2}" $dir
  fi
}

mkcd() {
  mkdir -p $1 && cd $1
}

f() {
  default_path=./
  path_to_open=${1:-$default_path}
  xdg-open $path_to_open >/dev/null 2>&1 &
  disown
}

gcl() {
  mkdir -p ~/gitclone && cd ~/gitclone && git clone --depth=1 "$1" && cd "$(basename "$1" .git)"
}

slugify() {
  if [[ -z "$1" ]]; then
    echo "Usage: slugify <filename>"
    return 1
  fi

  local filepath="$1"
  local dir=$(dirname "$filepath")
  local ext="${filepath##*.}"
  local base=$(basename "$filepath" ."$ext")

  # Slugify: lowercase, replace spaces with hyphens, remove special chars
  local slug=$(echo "$base" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g' | sed -E 's/^-+|-+$//g')

  local newpath="$dir/$slug.$ext"
  mv "$filepath" "$newpath"
  echo "Renamed to: $newpath"
}

toggle_comment_range() {
  local range="$1"
  local file="$2"
  local apply="${3:-false}" # true = apply changes, false = preview only

  if [[ -z "$range" || -z "$file" ]]; then
    echo "Usage: toggle_comment_range <start_line,end_line> <file> [true|false]"
    return 1
  fi

  # simulate the changes without modifying the file
  local new
  new=$(sed "${range}{
    s/^#//;
    t;
    s/^/#/
  }" "$file")

  # show only the changed lines
  diff <(cat "$file") <(echo "$new") | rg '^[<>]' | sed 's/^/> /'

  # apply changes if requested
  if [[ "$apply" == "true" ]]; then
    sudo sed -i "${range}{
      s/^#//;
      t;
      s/^/#/
    }" "$file"
    echo "Changes applied with sudo to $file."
  else
    echo "Preview only. No changes were applied. Pass 'true' as third argument to apply."
  fi
}

toggle_with_selection() {
  selection=$(cat --number /etc/hosts | fzf --multi | awk '{print $1}' | sort)
  first=$(echo "$selection" | head -n1)
  last=$(echo "$selection" | tail -n1)
  [ -z "$selection" ] && return
  range="$first,$last"
  toggle_comment_range "$range" /etc/hosts true
}

toggle_yt() {
  toggle_comment_range "24,27" /etc/hosts true
}
