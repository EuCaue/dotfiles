#!/usr/bin/env bash
set -euo pipefail

# atalho do GNOME herda PATH mínimo; zk e afins vivem em ~/.local/bin
export PATH="$HOME/.local/bin:$PATH"

vault=${ZK_NOTEBOOK_DIR:-$(xdg-user-dir DOCUMENTS 2>/dev/null || echo "$HOME/Documents")/zk}
export ZK_NOTEBOOK_DIR="$vault"

session=${ZK_SESSION:-zk}
window=INBOX
target=$session:$window
current() { tmux display-message -p -t "$target" '#{pane_current_command}'; }

created_session=false
if ! tmux has-session -t "$session" 2>/dev/null; then
  tmuxp load -d "$HOME/.config/tmuxp/$session.yaml"
  created_session=true
fi

window_existed=true
if ! tmux list-windows -t "$session" -F '#{window_name}' | grep -Fqx -- "$window"; then
  tmux new-window -t "$session" -n "$window" -c "$vault"
  window_existed=false
fi

# tmuxp sobe os panes de forma assíncrona: espera o nvim antes de focar
if [ "$created_session" = true ] && [ "$window_existed" = true ]; then
  for _ in {1..15}; do
    [ "$(current)" = nvim ] && break
    sleep 0.2
  done
fi

if [ "$(current)" != nvim ]; then
  tmux send-keys -l -t "$target" "$(printf '%q ' nvim "$vault/INBOX.md")"
  tmux send-keys -t "$target" Enter
fi

if [ -n "${TMUX:-}" ]; then
  exec tmux switch-client -t "$target"
fi

exec tmux attach-session -t "$target"
