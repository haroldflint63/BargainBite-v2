# Sourced by run.sh and build_web.sh. Fills DEFINES with --dart-define flags.
#
# Anything passed to --dart-define can be read out of the compiled app, so only
# public values are listed. AI provider keys belong in the host's environment
# variables, where api/ai/[provider].mjs reads them.
PUBLIC_VARS=(SUPABASE_URL SUPABASE_ANON_KEY GOOGLE_MAPS_API_KEY AI_PROXY_URL)

DEFINES=()
for name in "${PUBLIC_VARS[@]}"; do
  value="${!name:-}"
  if [[ -z "$value" && -f "$ROOT_DIR/.env" ]]; then
    value="$(sed -n "s/^$name=//p" "$ROOT_DIR/.env" | tail -1)"
  fi
  if [[ -n "$value" ]]; then
    DEFINES+=("--dart-define=$name=$value")
  fi
done
