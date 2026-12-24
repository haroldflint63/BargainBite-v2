#!/usr/bin/env bash
# Run the app locally with the public values from .env.
#
# Usage:
#   ./scripts/run.sh            # default: chrome
#   ./scripts/run.sh macos      # any Flutter device id
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT_DIR/scripts/dart_defines.sh"

PLATFORM="${1:-chrome}"
shift || true

cd "$ROOT_DIR/bb_app"
exec flutter run -d "$PLATFORM" ${DEFINES[@]+"${DEFINES[@]}"} "$@"
