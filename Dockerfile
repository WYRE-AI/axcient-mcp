# Multi-stage build for efficient container size.
# Build with: docker build --platform linux/amd64 --build-arg GITHUB_TOKEN=$(gh auth token) -t axcient-mcp .
FROM node:26.15.1-alpine AS builder

ARG VERSION="unknown"
ARG COMMIT_SHA="unknown"
ARG BUILD_DATE="unknown"
ARG GITHUB_TOKEN

WORKDIR /app

COPY package*.json ./

# Install dependencies with GitHub Packages auth for @wyre-ai/* scope.
# --ignore-scripts prevents lifecycle scripts from running before source is copied.
RUN echo "@wyre-ai:registry=https://npm.pkg.github.com" > .npmrc && \
    echo "//npm.pkg.github.com/:_authToken=${GITHUB_TOKEN}" >> .npmrc && \
    npm ci --ignore-scripts && \
    rm -f .npmrc

COPY . .

RUN npm run build

# Prune dev dependencies in the builder so the production stage copies a
# runtime-only node_modules (no re-install, no registry auth needed).
RUN npm prune --omit=dev && npm cache clean --force

# Production stage
FROM node:26.15.1-alpine AS production

RUN apk -U upgrade --no-cache

RUN addgroup -g 1001 -S axcient && \
    adduser -S axcient -u 1001 -G axcient

WORKDIR /app

COPY --from=builder /app/package*.json ./
COPY --from=builder /app/dist ./dist
COPY --from=builder /app/node_modules ./node_modules

# Remove the npm CLI from the production image — the runtime only needs `node`,
# and npm's bundled dependencies regularly trip vulnerability scanners.
RUN rm -rf /usr/local/lib/node_modules/npm /usr/local/bin/npm /usr/local/bin/npx && \
    chown -R axcient:axcient /app

USER axcient

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
  CMD wget --no-verbose --tries=1 --spider http://localhost:8080/health || exit 1

ENV NODE_ENV=production
ENV LOG_LEVEL=info
ENV MCP_TRANSPORT=http
ENV MCP_HTTP_PORT=8080
# All interfaces inside the container. Startup still refuses to listen without
# a real CONDUIT_S2S_SECRET. MCP_ALLOW_INSECURE_DEV=1 binds 127.0.0.1 only, so
# this 0.0.0.0 default does not apply to the insecure bypass.
ENV MCP_HTTP_HOST=0.0.0.0
# Gateway mode reads the API key from X-Axcient-Api-Key and does not fall
# back to AXCIENT_API_KEY.
ENV AUTH_MODE=gateway

CMD ["node", "dist/index.js"]

ARG VERSION="unknown"
ARG COMMIT_SHA="unknown"
ARG BUILD_DATE="unknown"

LABEL maintainer="engineering@wyre.ai"
LABEL version="${VERSION}"
LABEL org.opencontainers.image.title="axcient-mcp"
LABEL org.opencontainers.image.description="Model Context Protocol server for Axcient x360Recover"
LABEL org.opencontainers.image.version="${VERSION}"
LABEL org.opencontainers.image.created="${BUILD_DATE}"
LABEL org.opencontainers.image.revision="${COMMIT_SHA}"
LABEL org.opencontainers.image.source="https://github.com/WYRE-AI/axcient-mcp"
LABEL org.opencontainers.image.documentation="https://github.com/WYRE-AI/axcient-mcp/blob/main/README.md"
LABEL org.opencontainers.image.url="https://github.com/WYRE-AI/axcient-mcp/pkgs/container/axcient-mcp"
LABEL org.opencontainers.image.vendor="Wyre Technology"
LABEL org.opencontainers.image.licenses="Apache-2.0"

# MCP Registry ownership annotation (must match `name` in server.json)
LABEL io.modelcontextprotocol.server.name="io.github.WYRE-AI/axcient-mcp"
