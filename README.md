# Hermes Finance container image

Builds [Hermes Finance](https://github.com/apelabs-dev/hermes-finance) for a Linux AMD64 Docker host and publishes to:

```text
ghcr.io/darkrobon-ops/hermes-finance-image:latest
```

The publishing workflow runs daily, manually from Actions, and when its build files change on `main`. It selects the latest stable upstream release. Until a release catches up to the original installation commit `b381d4e65c302448bddd985a0c101d54981d8feb`, it keeps that baseline to avoid an initial downgrade. Divergent release history stops publication for review.

Each successful build publishes `latest` and `sha-FULL_SOURCE_COMMIT`. Source tags may be rebuilt with newer base images; pin a registry digest to preserve exact image bytes. The build runs a package import check, not the full upstream test suite.

## Portainer

After the package has been published and made public, change the existing stack to:

```yaml
image: ghcr.io/darkrobon-ops/hermes-finance-image:latest
pull_policy: always
```

Keep the existing command, networking, environment variables, and both named volumes. Back up both data and configuration before an upgrade. Then update the stack with **Re-pull image** enabled. A database migration may require restoring its matching backup to roll back.

The image uses `/data` for database and cached data and `/home/app/.config/hermes-finance` for credentials. It runs as UID/GID 10001. The default command listens only on loopback; existing installations should keep their configured `serve` command and built-in login.

The image installs core dependencies only. Optional MCP, PDF import, photo background removal, the Hermes executable, and custom login session modifications are not included.

## First publication

GitHub packages are private by default. The repository can remain private while the container package is made public in the package's settings. No financial database or account credentials are part of the build.

## Source and license

The upstream application is AGPL-3.0-or-later. Exact source is available at `https://github.com/apelabs-dev/hermes-finance/tree/FULL_SOURCE_COMMIT`; the image's `org.opencontainers.image.revision` label and source tag identify that commit. The upstream source includes its license.
