#!/usr/bin/env bash
# Pushes this repository to git@github.com:Tekromancy/ephemeris.git, tags v1.0.0,
# optionally configures GitHub marketplace topics via `gh`, and prints submission URLs.
set -euo pipefail

REMOTE_URL="${1:-git@github.com:Tekromancy/ephemeris.git}"
REPO_SLUG="Tekromancy/ephemeris"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

cd "${SCRIPT_DIR}"

if command -v omarchy >/dev/null 2>&1; then
  echo "==> Validating Quickshell plugin contract..."
  omarchy plugin validate "${SCRIPT_DIR}"
  if [[ -n "${OMARCHY_PATH:-}" ]] && command -v qmllint >/dev/null 2>&1; then
    qmllint -I "${OMARCHY_PATH}/shell" "${SCRIPT_DIR}/BarWidget.qml"
  fi
fi

if [[ ! -d .git ]]; then
  git init -b main
else
  git branch -M main
fi

if git remote get-url origin >/dev/null 2>&1; then
  git remote set-url origin "${REMOTE_URL}"
else
  git remote add origin "${REMOTE_URL}"
fi

git add -A
if ! git diff --cached --quiet; then
  git commit -m "Release Ephemeris v1.0.0 — Observatory Dark theme & Picture of the Day bar plugin"
fi

# Reconcile gracefully if GitHub initialized the repo with a stub README/LICENSE
if git ls-remote --exit-code --heads origin main >/dev/null 2>&1; then
  git fetch origin main
  git merge --allow-unrelated-histories -X ours --no-edit origin/main || true
fi

git push -u origin main
git tag -f v1.0.0
git push -f origin v1.0.0

if command -v gh >/dev/null 2>&1; then
  echo "==> Setting GitHub description and marketplace topics via gh..."
  gh repo edit "${REPO_SLUG}"     --description "Ephemeris: Observatory Dark theme & multi-source Picture of the Day Quickshell bar widget for Omarchy"     --add-topic omarchy     --add-topic omarchy-theme     --add-topic omarchy-plugin     --add-topic quickshell     --add-topic hyprland >/dev/null 2>&1 || true
fi

cat <<'EOF'

========================================================================
Pushed to git@github.com:Tekromancy/ephemeris.git (v1.0.0)!

Submit https://github.com/Tekromancy/ephemeris to both official catalogs:
  1. Theme Marketplace : https://themes.omarchy.org/guide
  2. Plugin Marketplace: https://plugins.omarchy.org/publish.html
========================================================================
EOF
