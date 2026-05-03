#!/usr/bin/env bash
# Build the BargainBite web bundle with .env keys injected as --dart-define.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_DIR="$ROOT_DIR/bb_app"
ENV_FILE="$ROOT_DIR/.env"

DEFINES=()
if [[ -f "$ENV_FILE" ]]; then
  while IFS='=' read -r key value; do
    [[ -z "${key// }" || "$key" =~ ^# ]] && continue
    key="$(echo "$key" | xargs)"
    if [[ -n "$value" ]]; then
      DEFINES+=(--dart-define="$key=$value")
    fi
  done < "$ENV_FILE"
fi

cd "$APP_DIR"
echo "[build_web.sh] flutter build web --release with ${#DEFINES[@]} dart-defines"
flutter build web --release --no-tree-shake-icons "${DEFINES[@]}"
echo "[build_web.sh] Output: $APP_DIR/build/web"
