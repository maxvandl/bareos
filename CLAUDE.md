# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

Docker images and a `docker-compose.yml` stack for Bareos 25 (director, storage
daemon, file daemon, web UI, REST API) plus a PostgreSQL catalog and a Postfix
relay. There is no application code: the repo is six image Dockerfiles with
their `docker-entrypoint.sh` scripts, `packages/Dockerfile` (compiles Bareos
from source), the compose file and CI. `README.md` is the
user-facing reference for `.env` variables, data layout and troubleshooting —
update it when behaviour changes.

## Commands

```bash
# Lint (same hooks as CI: gitleaks, shellcheck, hadolint, yaml, whitespace)
pre-commit run --all-files
pre-commit run shellcheck --all-files                 # one hook
pre-commit run hadolint-docker --files api/Dockerfile # one file

# Build / run
cp .env.dist .env            # replace every "changeme" ([A-Za-z0-9] only), set ADMIN_MAIL
make                         # all images (= docker compose build); first run compiles Bareos
make bareos-fd               # one image; make debs = only the Bareos packages
make build UBUNTU_VERSION=24.04   # .env picks 26.04 (default) or 24.04
docker compose up -d --wait --wait-timeout 300
docker compose ps            # everything should be "healthy"

# Smoke test (what the CI compose-test job checks)
printf 'status client=bareos-fd\nstatus storage=File\n' | docker compose exec -T bareos-dir bconsole
printf 'run job=BackupCatalog yes\nwait\nmessages\n'   | docker compose exec -T bareos-dir bconsole

# Re-run first-start configuration (config is generated only once, see below)
docker compose down && rm -rf data/bareos/config/* && docker compose up -d
```

There are no unit tests. The only test suite is the `compose-test` job in
`.github/workflows/docker-publish.yml`; reproduce its steps locally with the
commands above when changing an entrypoint or the compose file.

## Architecture

### Image pattern (all six build contexts)

- Every Dockerfile declares both `ubuntu:24.04@sha256:…` and `ubuntu:26.04@sha256:…`
  as named stages and selects one with `FROM base-${UBUNTU_VERSION}`. The digests
  are repeated in all seven Dockerfiles; Renovate moves them, the tags stay fixed.
- Bareos is not installed from an apt repository (`download.bareos.org/current`
  only has next-major pre-releases). `packages/Dockerfile` clones the tag
  `Release/${BAREOS_VERSION}`, checks it against `BAREOS_COMMIT`, runs the
  upstream `debian/rules` and exports a flat apt repo as a scratch image.
  `dir`/`sd`/`fd`/`webui` bind-mount it as the named build context
  `bareos-debs` (`additional_contexts: service:bareos-debs` in compose, a
  downloaded artifact directory in CI). Upstream quirks handled there: build
  deps missing from `debian/control`, system tests disabled, the unused Vue
  web UI (`bareos-webui-new`) stubbed out and dropped.
- Local builds are native (arm64 works); CI publishes `dir`/`sd`/`fd` for
  `linux/amd64` only because the package artifact is amd64, while `webui`
  (arch-independent package), `api` and `smtpd` are also built for arm64.
- At build time the package-generated config is packed into `/bareos-*.tgz`.
  At first start the entrypoint unpacks it into the mounted (empty) config
  volume, rewrites it with `sed` from the environment, and touches
  `bareos-config.control` so it never runs again. Consequence: changing `.env`
  has no effect on an existing `data/bareos/config/*` — it must be removed.
- The director has a second guard, `bareos-db.control`, for catalog creation.
  That step is idempotent (role password synced, existing DB kept) because the
  config volume and `data/pgsql` can be reset independently.

### Secrets flow

`.env` → compose `secrets:` (`environment:` source) → `/run/secrets/*` →
`*_FILE` variables → `file_env` in the entrypoint → written into config files →
`unset` before `exec "$@"`. CI fails if `/proc/1/environ` of `bareos-dir`,
`bareos-sd`, `bareos-fd` or `smtpd` contains `PASSWORD=` or `PGUSER=`, so any new
secret must follow the same path and be added to the `unset` list. Known
exceptions: `bareos-exporter` (`DB_PASSWORD` in env) and `WEBHOOK_URL` in the
director (read by `webhook-notify` at job time).

Passwords are substituted with `sed` using `#`/`|` delimiters, hence the
`[A-Za-z0-9]`-only rule; `gen_password` produces values in that alphabet.
Passwords baked in at image build (`.rndpwd`, `bareos-mon`) are rotated on
first start.

### Things that must be kept in sync by hand

- `file_env` and `gen_password` are copy-pasted into each entrypoint (separate
  build contexts, no shared layer).
- The component matrix is duplicated in the `build-scan` and `publish` jobs of
  `docker-publish.yml`, and `compose-test` pulls build cache by scope name
  `<component>-<ubuntu>` (plus `debs-<ubuntu>` from the `packages` job); adding or renaming a component touches all three plus
  `docker-compose.yml`.
- Image tags in `docker-compose.yml` carry the Bareos version (`25.1.3`), which
  must match `BAREOS_VERSION` in `packages/Dockerfile`; the API follows
  `BAREOS_RESTAPI_VERSION` in `api/Dockerfile`.
- `PG_CLIENT_VERSION` in `director-pgsql/Dockerfile` and `client/Dockerfile`
  must equal the `postgres` image major in `docker-compose.yml` (`pg_dump` for
  `BackupCatalog`).

### Networks and privileges

`bareos-db` sits only on the `internal: true` network `catalog`, reachable from
the director and the exporter. All services share the `x-hardening` anchor
(`cap_drop: ALL`, `no-new-privileges`, pid/memory limits); entrypoints start as
root to fix ownership, then the daemon drops to `bareos` (the file daemon via
`setpriv`).
The web UI container runs php-fpm and apache side by side from its entrypoint
and exits when either does.

## CI and releases

- `docker-publish.yml`: `packages` (compile Bareos, upload `.deb` artifact) →
  `build-scan` (Trivy, fixable CRITICAL fails) →
  `compose-test` (full stack per Ubuntu variant) → `publish` to
  `ghcr.io/<owner>/bareos-{dir,sd,fd,webui,api,smtpd}` with cosign signing, SBOM
  and provenance. Publish is skipped on pull requests.
- A release is a git tag `MAJOR.MINOR.PATCH` equal to the Bareos version; it
  produces `<version>-ubuntu<ver>` tags, and the bare `<version>` for 26.04.
  `latest` comes from `main`, 26.04 only.
- Actions are pinned by commit SHA with a version comment; keep that format.
- CodeQL runs through GitHub's default setup — do not add a CodeQL workflow
  file, it is rejected while default setup is enabled.
- Renovate (`renovate.json5`) is the only dependency bot; two custom regex
  managers track `BAREOS_RESTAPI_VERSION` (with the `bareos-api` tag in
  `docker-compose.yml`) and `PG_CLIENT_VERSION`.

## Conventions

- Shell scripts: `#!/usr/bin/env bash`, `set -euo pipefail`, tab indentation,
  shellcheck-clean.
- Dockerfiles: hadolint-clean; `DL3008` (unpinned apt) and `DL3006` are ignored
  inline on purpose. Accepted Trivy config findings live in `.trivyignore`.
- The web UI rejects POSTs without an `Origin`/`Sec-Fetch-Site` same-origin
  proof; scripted logins (CI) must send `Origin`.
- `CONTRIBUTING.md` is inherited from the upstream `barcus/bareos` project and
  is stale (refers to `master` and the upstream issue tracker); the default
  branch here is `main`.
- `.env` and `data/` hold live secrets and are git-ignored.
