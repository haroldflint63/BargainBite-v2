#!/usr/bin/env bash
# Draws every diagram in the documents, and fails if one has a mistake. GitHub
# would show an error in its place. Needs Chrome.
set -euo pipefail
cd "$(dirname "$0")/.."

chrome=$(command -v google-chrome || echo '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome')
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
printf '{"executablePath": "%s"}' "$chrome" > "$work/chrome.json"

export PUPPETEER_SKIP_DOWNLOAD=1
grep -rl '^```mermaid' README.md docs | while read -r file; do
  echo "$file"
  npx --yes @mermaid-js/mermaid-cli@12.2.0 --quiet --puppeteerConfigFile "$work/chrome.json" \
    --input "$file" --output "$work/drawn.md" < /dev/null
done
