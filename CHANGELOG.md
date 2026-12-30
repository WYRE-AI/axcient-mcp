# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Security

- Node HTTP transport: replaced the Access-Control-Allow-Origin wildcard with an exact Origin allowlist (CORS_ALLOWED_ORIGINS) and Vary: Origin.
- Bump `@hono/node-server` from 1.19.x to 2.1.13 (npm override `^2.1.6`; transitive via `@modelcontextprotocol/node`) to clear GHSA-rmxm-3fg6-px4f (`serveStatic` double-decodes the request path) and the 2.1.6 fixes for GHSA-jpvv-r467-5p4w and GHSA-qv5m-9pm6-hqp3. Major bump: 2.x needs Node 20 or later, and the MCP HTTP transport API is unchanged. `@hono/node-server` `^2.1.6` is also a direct dependency, and `@modelcontextprotocol/server` is floored at `^2.4.0` (the peer of `@modelcontextprotocol/node` 2.1.2), so npm installs of the published package resolve the fixed 2.x without relying on the override.
- Bump vite to 8.4.3 (via lockfile refresh) to fix CVE-2026-140097 / GHSA-p4f5-76q4-ffq7 in the dev server (WYREAI-2194).

### Fixed

- **The HTTP transport no longer exits on a malformed request (WYREAI-741).** The request
  target was parsed against the client-supplied `Host` header, and a value that does not parse
  (or a target such as `//`) threw inside the request listener before authentication. The
  target is now parsed against a fixed base, so `Host` is no longer consulted, and a target
  that still cannot be parsed gets a `400` JSON response while the server keeps running.

### Changed

- Release images are now signed with cosign keyless signing (Sigstore, GitHub OIDC), by digest. The release workflow pin moves to `WYRE-AI/reusable-workflows@4c8ca03`, and the caller grants `actions: read`, which that version's security scan requests. See "Verifying the image" in the README.
