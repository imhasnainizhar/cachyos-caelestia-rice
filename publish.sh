#!/usr/bin/env bash
# Create the private GitHub repo cachyos-caelestia-rice on the logged-in account and push main.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

if ! gh auth status >/dev/null 2>&1; then
  gh auth login --web --git-protocol https
fi
gh auth setup-git

read -r ID LOGIN < <(gh api user --jq '"\(.id) \(.login)"')
git config user.name "Hasnain Izhar"
git config user.email "${ID}+${LOGIN}@users.noreply.github.com"
git commit --amend --reset-author --no-edit

gh repo create cachyos-caelestia-rice --private --source=. --remote=origin --push \
  --description "CachyOS Hyprland Caelestia CoD rice"
echo "Repo: https://github.com/${LOGIN}/cachyos-caelestia-rice"
