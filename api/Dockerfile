# syntax=docker/dockerfile:1
# Build context: src/   (docker build -f api/Dockerfile src)

# Fixed base image tag. Pin the exact version after checking it with:
#   docker run --rm node:24-bookworm-slim node -v
ARG NODE_IMAGE=node:24-bookworm-slim

# ---------------------------------------------------------------------------
# Stage 1: build the Python virtualenv with the gbstats package
# ---------------------------------------------------------------------------
FROM ${NODE_IMAGE} AS pybuild
RUN apt-get update && apt-get install -y --no-install-recommends \
      python3 python3-venv \
    && rm -rf /var/lib/apt/lists/*
# Poetry lives in its own venv so it never reaches the final image
RUN python3 -m venv /opt/poetry \
    && /opt/poetry/bin/pip install --no-cache-dir poetry==1.8.5 \
    && python3 -m venv /opt/venv
WORKDIR /build
# Dependencies first (cached layer), code afterwards
COPY packages/stats/pyproject.toml packages/stats/poetry.lock ./
RUN /opt/poetry/bin/poetry export -f requirements.txt --without dev --without-hashes -o requirements.txt \
    && /opt/venv/bin/pip install --no-cache-dir -r requirements.txt
COPY packages/stats ./
RUN /opt/poetry/bin/poetry build \
    && /opt/venv/bin/pip install --no-cache-dir --no-deps dist/*.whl

# ---------------------------------------------------------------------------
# Stage 2: install Node dependencies and compile the monorepo
# ---------------------------------------------------------------------------
FROM ${NODE_IMAGE} AS nodebuild
ENV NODE_OPTIONS="--max-old-space-size=4096"
RUN apt-get update && apt-get install -y --no-install-recommends \
      build-essential python3 ca-certificates libkrb5-dev \
    && npm install -g pnpm@10.33.4 node-gyp \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /build
# Lockfile and manifests first so the dependency layers are cached
COPY patches ./patches
COPY pnpm-lock.yaml ./
RUN pnpm fetch
COPY .npmrc package.json pnpm-workspace.yaml ./
COPY packages/front-end/package.json ./packages/front-end/
COPY packages/back-end/package.json ./packages/back-end/
COPY packages/sdk-js/package.json ./packages/sdk-js/
COPY packages/sdk-react/package.json ./packages/sdk-react/
COPY packages/remote-saved-groups-csv-parser/package.json ./packages/remote-saved-groups-csv-parser/
COPY packages/shared/package.json ./packages/shared/
COPY packages/stats-ts/package.json ./packages/stats-ts/
RUN GB_SKIP_PREPARE=1 pnpm install --frozen-lockfile --offline
# The kerberos native addon (MongoDB GSSAPI) must be compiled from source
RUN pnpm rebuild kerberos
# Source code last
COPY packages ./packages
COPY skills-src ./skills-src
RUN pnpm build \
    && test -f packages/back-end/dist/server.js \
    && CI=true GB_SKIP_PREPARE=1 pnpm install --frozen-lockfile --offline --prod --no-optional \
    && CI=true pnpm prune --prod --no-optional \
    && rm -rf packages/front-end

# ---------------------------------------------------------------------------
# Stage 3: final runtime image (only what is needed to run the API)
# ---------------------------------------------------------------------------
FROM ${NODE_IMAGE}
# python3 must be at the same path as in pybuild, because the venv points to it.
# libgssapi-krb5-2 is loaded at runtime by the kerberos addon.
RUN apt-get update && apt-get install -y --no-install-recommends \
      python3 libgssapi-krb5-2 \
    && rm -rf /var/lib/apt/lists/*
ENV PATH="/opt/venv/bin:${PATH}" \
    PYTHONDONTWRITEBYTECODE=1
WORKDIR /app
COPY --from=pybuild /opt/venv /opt/venv
COPY --from=nodebuild /build/node_modules ./node_modules
COPY --from=nodebuild /build/packages ./packages
COPY --from=nodebuild /build/package.json ./package.json
# Local uploads directory, owned by the runtime user (a volume is mounted here)
RUN mkdir -p packages/back-end/uploads \
    && chown -R 1000:1000 packages/back-end/uploads
# Non-root user, given by its numeric UID (the "node" user)
USER 1000:1000
WORKDIR /app/packages/back-end
EXPOSE 3100
CMD ["node", "dist/server.js"]