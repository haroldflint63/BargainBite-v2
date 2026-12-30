#!/usr/bin/env bash
# Checks that a deployed site answers. Changes nothing and calls no AI service.
#
#   ./scripts/smoke_test.sh https://bargainbyte-csun.vercel.app
set -euo pipefail

site="${1:?Usage: smoke_test.sh <address of the site>}"
failed=0

# check <what> <expected text> <curl arguments>
check() {
  local what="$1" expected="$2" page
  shift 2
  page="$(curl --silent --show-error --max-time 20 --retry 3 "$@" || true)"
  if [[ "$page" == *"$expected"* ]]; then
    echo "ok      $what"
  else
    echo "FAILED  $what: \"$expected\" is missing"
    failed=1
  fi
}

check 'The app opens' '<title>BargainByte' "$site/"
check 'A page of the app opens by its address' '<title>BargainByte' "$site/plan"
check 'A recipe has its own page' '<title>Microwave Mug Eggs' "$site/recipes/r_mug_eggs"
check 'The page allows only its own scripts' "script-src 'self'" --head "$site/"
check 'The API answers' '"status":"ok"' "$site/api/health"
check 'Other websites cannot use the API' 'forbidden_origin' \
  --request POST --header 'Origin: https://example.com' "$site/api/ai/agent"
exit "$failed"
