#!/usr/bin/env bash
# Run the BargainBite Flutter app with environment variables from .env injected
# as compile-time constants (--dart-define).
#
# Usage:
#   ./scripts/run.sh            # default: chrome
#   ./scripts/run.sh macos      # macOS desktop
#   ./scripts/run.sh -d ios     # any Flutter device flag
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_DIR="$ROOT_DIR/bb_app"
ENV_FILE="$ROOT_DIR/.env"

if [[ ! -f "$ENV_FILE" ]]; then
  echo "[run.sh] No .env found — copy .env.example to .env and fill in keys."
  cp "$ROOT_DIR/.env.example" "$ENV_FILE"
fi

# Build --dart-define args from .env
DEFINES=()
while IFS='=' read -r key value; do
  # skip blanks and comments
  [[ -z "${key// }" || "$key" =~ ^# ]] && continue
  # trim surrounding whitespace
  key="$(echo "$key" | xargs)"
  # only forward non-empty values
  if [[ -n "$value" ]]; then
    DEFINES+=(--dart-define="$key=$value")
  fi
done < "$ENV_FILE"

PLATFORM="${1:-chrome}"
shift || true

cd "$APP_DIR"
echo "[run.sh] flutter run -d $PLATFORM with ${#DEFINES[@]} environment vars"
exec flutter run -d "$PLATFORM" "${DEFINES[@]}" "$@"
