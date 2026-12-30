# The web app and its API in one container, for local use.
#
#   docker compose up --build

FROM ghcr.io/cirruslabs/flutter:3.29.2 AS build
RUN command -v python3 || (apt-get update && apt-get install -y --no-install-recommends python3)
WORKDIR /src
COPY bb_app/pubspec.yaml bb_app/pubspec.lock bb_app/
RUN cd bb_app && flutter pub get
COPY . .
# Public values only. Provider keys are read when the container runs.
ARG SUPABASE_URL
ARG SUPABASE_ANON_KEY
RUN ./scripts/build_web.sh

FROM node:22-alpine
WORKDIR /app
COPY --from=build /src/bb_app/build/web bb_app/build/web
COPY api api
COPY scripts/dev_server.mjs scripts/
ENV HOST=0.0.0.0 PORT=8080
USER node
EXPOSE 8080
HEALTHCHECK --interval=10s --timeout=3s --start-period=3s \
  CMD wget -qO /dev/null http://127.0.0.1:8080/api/health
CMD ["node", "scripts/dev_server.mjs"]
