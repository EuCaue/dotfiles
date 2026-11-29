#!/usr/bin/env bash
set -euo pipefail

MAIN_BRANCH="master"
WIP_BRANCH="wip"
REMOTE="origin"

STASH_CREATED=0

confirm() {
  read -r -p "$1 [y/N] " answer
  [[ "$answer" == "y" || "$answer" == "Y" ]]
}

restore_stash() {
  [ "$STASH_CREATED" -eq 1 ] || return 0
  if git stash pop; then
    STASH_CREATED=0
  else
    echo "Stash pop conflicted. Resolve it, then run 'git stash drop'."
    exit 1
  fi
}

echo "This will squash '${WIP_BRANCH}' into '${MAIN_BRANCH}' as one commit."
echo

git fetch "$REMOTE"

echo "Changes that will enter the monthly commit:"
git diff --stat "${MAIN_BRANCH}..${WIP_BRANCH}"
echo

git log --oneline "${MAIN_BRANCH}..${WIP_BRANCH}" || true
echo

confirm "Continue?" || exit 0

if [ -n "$(git status --porcelain)" ]; then
  git stash push --include-untracked -m "monthly-squash: local changes"
  STASH_CREATED=1
fi

git checkout "$MAIN_BRANCH"

echo
echo "Applying squash merge..."
git merge --squash "$WIP_BRANCH"

echo
echo "Now write your commit message."
git commit
git push

echo
if confirm "Reset '${WIP_BRANCH}' to '${MAIN_BRANCH}' now?"; then
  git checkout "$WIP_BRANCH"
  git reset --hard "$MAIN_BRANCH"

  echo
  if confirm "Force update remote '${REMOTE}/${WIP_BRANCH}' with --force-with-lease?"; then
    git push --force-with-lease "$REMOTE" "$WIP_BRANCH"
  fi
  restore_stash
else
  restore_stash
fi

echo
echo "Done."
echo "'${MAIN_BRANCH}' has the clean commit."
echo "'${WIP_BRANCH}' is synced with '${MAIN_BRANCH}' unless you skipped the reset."
