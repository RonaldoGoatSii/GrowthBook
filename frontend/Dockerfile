# syntax=docker/dockerfile:1
# Build context: src/   (docker build -f frontend/Dockerfile src)

# Fixed base image tag (pin the exact version, as in the API Dockerfile)
ARG NODE_IMAGE=node:24-bookworm-slim

# ---------------------------------------------------------------------------
# Stage 1: install Node dependencies and compile the monorepo
# ---------------------------------------------------------------------------
FROM ${NODE_IMAGE} AS nodebuild
ENV NODE_OPTIONS="--max-old-space-size=4096"
RUN apt-get update && apt-get install -y --no-install-recommends \
      build-essential python3 ca-certificates libkrb5-dev \
    && npm install -g pnpm@10.33.4 node-gyp \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /build
# Lockfile and manifests first so the dependency layers are cached
COPY src/patches ./patches
COPY src/pnpm-lock.yaml ./
RUN pnpm fetch
COPY src/.npmrc src/package.json src/pnpm-workspace.yaml ./
COPY src/packages/front-end/package.json ./packages/front-end/
COPY src/packages/back-end/package.json ./packages/back-end/
COPY src/packages/sdk-js/package.json ./packages/sdk-js/
COPY src/packages/sdk-react/package.json ./packages/sdk-react/
COPY src/packages/remote-saved-groups-csv-parser/package.json ./packages/remote-saved-groups-csv-parser/
COPY src/packages/shared/package.json ./packages/shared/
COPY src/packages/stats-ts/package.json ./packages/stats-ts/
RUN GB_SKIP_PREPARE=1 pnpm install --frozen-lockfile --offline
RUN pnpm rebuild kerberos
COPY src/packages ./packages
COPY src/skills-src ./skills-src
RUN pnpm build \
    && test -d packages/front-end/.next \
    && CI=true GB_SKIP_PREPARE=1 pnpm install --frozen-lockfile --offline --prod --no-optional \
    && CI=true pnpm prune --prod --no-optional

# ---------------------------------------------------------------------------
# Stage 2: final runtime image (only what is needed to run Next.js)
# ---------------------------------------------------------------------------
FROM ${NODE_IMAGE}
ENV NEXT_TELEMETRY_DISABLED=1
WORKDIR /app
COPY --from=nodebuild /build/node_modules ./node_modules
COPY --from=nodebuild /build/packages ./packages
COPY --from=nodebuild /build/package.json ./package.json
# The back-end is not needed here; Next.js needs a writable cache directory
RUN rm -rf packages/back-end packages/front-end/.next/cache \
    && mkdir -p packages/front-end/.next/cache \
    && chown 1000:1000 packages/front-end/.next/cache
# Non-root user, given by its numeric UID (the "node" user)
USER 1000:1000
WORKDIR /app/packages/front-end
EXPOSE 3000
CMD ["node", "node_modules/next/dist/bin/next", "start"]