#!/usr/bin/env bash
# Copy the live configs into this repo, commit, and push.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

cp "$HOME/.aerospace.toml" "$REPO_DIR/.aerospace.toml"
rsync -a --delete --exclude '.DS_Store' "$HOME/.hammerspoon/" "$REPO_DIR/hammerspoon/"

cd "$REPO_DIR"
git add -A

if git diff --cached --quiet; then
  echo "Already up to date."
  exit 0
fi

git commit -m "Backup $(date '+%Y-%m-%d %H:%M')"

if git remote get-url origin >/dev/null 2>&1; then
  git push
  echo "Pushed to GitHub."
else
  echo "No 'origin' remote configured; commit created locally only."
fi
