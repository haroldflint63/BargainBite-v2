#!/usr/bin/env bash
# Build the web bundle and place the AI proxy next to it, ready to deploy.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT_DIR/scripts/dart_defines.sh"

cd "$ROOT_DIR/bb_app"
flutter build web --release ${DEFINES[@]+"${DEFINES[@]}"}

mkdir -p build/web/api
cp -R "$ROOT_DIR/api/." build/web/api/
echo "[build_web.sh] Output: $ROOT_DIR/bb_app/build/web"
