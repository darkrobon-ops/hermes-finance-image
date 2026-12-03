# Hermes Finance container image

[![Publish Hermes Finance image](https://github.com/darkrobon-ops/hermes-finance-image/actions/workflows/publish.yaml/badge.svg)](https://github.com/darkrobon-ops/hermes-finance-image/actions/workflows/publish.yaml)

Community-maintained container packaging for [Hermes Finance](https://github.com/apelabs-dev/hermes-finance), a self-hosted personal finance dashboard. This project is maintained independently of the upstream application.

Pull the public image from GitHub Container Registry. No GitHub account, registry login, or local image build is required:

```bash
docker pull ghcr.io/darkrobon-ops/hermes-finance-image:latest
```

[Container package](https://github.com/users/darkrobon-ops/packages/container/package/hermes-finance-image) · [Build history](https://github.com/darkrobon-ops/hermes-finance-image/actions/workflows/publish.yaml) · [Upstream documentation](https://github.com/apelabs-dev/hermes-finance/tree/main/docs)

## What is included

| Component | Details |
| --- | --- |
| Platform | Linux AMD64 (`linux/amd64`), suitable for an x86-64 server or VM |
| Runtime | Python 3.12 on Debian Bookworm slim |
| Application | Hermes Finance and its locked core dependencies |
| Process user | Non-root, UID/GID `10001:10001` |
| Default listener | `127.0.0.1:8765` |
| Persistent storage | Separate data and configuration volumes |

The image does not install the optional MCP, PDF import, or photo background-removal dependencies, a browser for Carfax lookups, or the Hermes agent executable. Use **No AI** or configure an API provider unless you extend the image with the required integration. Manual accounts and supported file imports can be used without bank API credentials; refer to upstream documentation for provider setup.

The deployment example targets Docker Engine on Linux with Docker Compose or Portainer's Docker Standalone environment. ARM, Docker Swarm, and Windows container deployments are outside the scope of this example.

## Quick start with Docker Compose

The [example Compose file](compose.yaml) starts with loopback-only access so the app's login can be configured before network access is enabled. It uses **host networking**, which shares the Linux host's network namespace. There is no `ports:` mapping; port `8765` must be free on the host.

### 1. Start the container

```bash
git clone https://github.com/darkrobon-ops/hermes-finance-image.git
cd hermes-finance-image
docker compose up -d
```

Run Docker commands with `sudo` if required by the host's configuration.

### 2. Complete initial setup

If the browser runs on the Docker host, open <http://127.0.0.1:8765/> directly.

For a remote host, run this on the computer with the browser, replacing `USER` and `DOCKER_HOST_IP`:

```bash
ssh -N -L 8765:127.0.0.1:8765 USER@DOCKER_HOST_IP
```

Leave the tunnel open and visit <http://127.0.0.1:8765/>. Complete setup and choose **Built-in login** for access from other devices. Set the username, password, authenticator, and recovery codes under **Settings → Access & security**.

On the Docker host, confirm login setup is complete:

```bash
docker exec hermes-finance finance access
```

The output must show **Built-in login** and **built-in login: set up** before proceeding.

### 3. Enable access through an HTTPS reverse proxy

Create a `.env` file beside `compose.yaml` after completing login setup:

```dotenv
FINANCE_BIND=192.168.1.20
FINANCE_PUBLIC_URLS=https://finance.example.com
```

Replace the example address with the Docker host's LAN address and the URL with the hostname served by the reverse proxy. Apply the configuration:

```bash
docker compose up -d
```

`FINANCE_BIND` is used by the Compose file to set `finance serve --host`; it is not a standalone application environment variable. `FINANCE_PUBLIC_URLS` identifies the externally used app URL, including an internal-only hostname. It does not create DNS records, open a firewall, or make the app public.

## Portainer setup

1. Select a **Docker Standalone** environment on a Linux AMD64 host.
2. Open **Stacks → Add stack**, name the stack `hermes-finance`, and paste [compose.yaml](compose.yaml) into the Web editor.
3. For a new installation, leave `FINANCE_BIND` and `FINANCE_PUBLIC_URLS` unset and deploy. No registry credentials are needed.
4. Follow the initial setup instructions above, using an SSH tunnel to the Docker host when needed.
5. After built-in login is ready, edit the stack and add `FINANCE_BIND` and `FINANCE_PUBLIC_URLS` under **Environment variables**, using values appropriate for the host and proxy.
6. Update the stack and visit the HTTPS hostname.

For an existing installation using the same image layout, update the image reference and pull policy in its current stack:

```yaml
image: ghcr.io/darkrobon-ops/hermes-finance-image:latest
pull_policy: always
```

Preserve its existing volume names, mount paths, networking, command, and environment variables. Choose **Update the stack** with **Re-pull image** enabled. Replacing a stack with an example that uses different volume names can start the app with an empty database.

## Reverse proxy and LAN-only access

Route a dedicated HTTPS hostname to `http://DOCKER_HOST_IP:8765`. This works with HAProxy, Nginx, Traefik, or another HTTP reverse proxy configured for the app.

| Proxy setting | Value |
| --- | --- |
| Backend address | Docker host's LAN IP |
| Backend port | `8765` |
| Backend protocol | HTTP |
| Host header | Preserve the original hostname |
| Forwarded scheme | Set `X-Forwarded-Proto: https` for HTTPS requests |
| URL path | Serve the application at `/` on its own hostname |
| Health check | TCP is suitable for this example |

For HAProxy, the HTTPS request-header rule is:

```haproxy
http-request set-header X-Forwarded-Proto https
```

Apply that rule to the HTTPS route. Configure DNS and a certificate for the chosen hostname. Restrict the app's backend port to the proxy's connecting address using the Docker host's firewall.

For LAN-only hosting, use internal DNS pointing to the proxy's LAN listener and restrict the frontend to LAN clients. A hostname restriction by itself does not make a WAN-facing listener private.

**“This computer only” means loopback-only**, even when all devices are on the same LAN. It rejects proxied requests. **“Behind your proxy login”** expects an authentication service that supplies a trusted identity; merely having a reverse proxy does not provide that. The example uses the app's built-in login. See the [upstream access model](https://github.com/apelabs-dev/hermes-finance/blob/main/docs/security.md) for other arrangements.

## Storage and configuration

The example creates these named volumes:

| Volume | Container path | Contents |
| --- | --- | --- |
| `hermes-finance-data` | `/data` | SQLite database, bank token backup log, cached images, and app data |
| `hermes-finance-config` | `/home/app/.config/hermes-finance` | Provider secrets and Alpaca key file |

Keep both volumes across container replacements. For bind mounts, ensure the directories are writable by UID/GID `10001:10001`.

Enter provider credentials through the app's setup or Settings pages. In its default standalone configuration, the app reads Plaid and AI keys from its credential files, rather than ordinary container environment variables. Consult [upstream configuration](https://github.com/apelabs-dev/hermes-finance/blob/main/docs/configuration.md) before changing credential paths or sources.

The container's restart policy restarts the server; it does not schedule bank synchronization. Use **Sync now** or configure scheduled jobs separately according to upstream guidance.

## Image updates

The publishing workflow is scheduled daily at **08:37 UTC**. It also runs manually from Actions and when the Dockerfile or workflow changes on `main`.

Each run selects upstream source, builds the image, performs an offline package import check, and publishes `latest` and a source-commit tag. The workflow does not run the full upstream test suite or deploy to anyone's Docker host. GitHub can delay scheduled runs or disable schedules on inactive public repositories; check [build history](https://github.com/darkrobon-ops/hermes-finance-image/actions/workflows/publish.yaml) when checking availability.

The source policy follows the latest stable upstream release, with `b381d4e65c302448bddd985a0c101d54981d8feb` as the minimum supported commit. While the latest release predates that commit, builds use the minimum commit. Once a stable release includes it, builds follow that release. Divergent history stops publication for maintainer review. The image therefore may contain changes newer than the latest release tag while that minimum applies.

To deploy an update:

1. Review the upstream release notes and the successful build's selected source.
2. Back up both persistent volumes and retain the currently running image.
3. In Portainer, choose **Update the stack → Re-pull image**. For Compose, run:

   ```bash
   docker compose pull
   docker compose up -d
   ```

4. Check the logs and verify the dashboard, accounts, and settings.

Publishing a refreshed image does **not** change a running container. Pulling an image alone also does not replace the running container; a redeployment is required.

### Tags and exact versions

| Reference | Meaning |
| --- | --- |
| `:latest` | Most recently published successful build under the source policy above |
| `:sha-FULL_SOURCE_COMMIT` | Build associated with a specific upstream source commit |
| `@sha256:IMAGE_DIGEST` | Exact published image content |

Source-commit tags may be rebuilt with refreshed base images and build tools. Use a registry digest when exact image bytes must stay fixed. The `org.opencontainers.image.revision` label records the upstream source commit.

## Backups and rollback

Back up **both** data and configuration before upgrading. Stop the app while copying its raw storage so the SQLite files form a consistent backup. For the example container, run on the Docker host:

```bash
umask 077
stamp=$(date +%Y%m%d-%H%M%S)
backup_dir="$HOME/hermes-finance-backups/$stamp"
mkdir -p "$backup_dir"
docker tag "$(docker inspect --format '{{.Image}}' hermes-finance)" "hermes-finance:rollback-$stamp"
docker stop hermes-finance
docker cp hermes-finance:/data "$backup_dir/data"
docker cp hermes-finance:/home/app/.config/hermes-finance "$backup_dir/config"
docker start hermes-finance
```

Confirm both copies succeeded before upgrading. If a copy fails, restart the container and resolve the backup issue first. These backups contain financial data and credentials; store them privately.

The app's **Download backup** and `finance backup` produce a consistent database export with bank tokens and login credentials removed. They do not include the configuration directory and are not a complete backup of the container's persistent storage. See [upstream backup and restore](https://github.com/apelabs-dev/hermes-finance/blob/main/docs/backup-restore.md).

New application versions can migrate the database on startup. Rolling back may require stopping the app and restoring the matching pre-upgrade data and configuration before deploying the previous image. Selecting an older image alone does not reverse a schema migration.

## Troubleshooting

```bash
docker logs --tail 100 hermes-finance
docker exec hermes-finance finance access
docker exec hermes-finance finance doctor
```

| Symptom | What to check |
| --- | --- |
| Server refuses a LAN bind | Complete built-in login on loopback before setting `FINANCE_BIND`. |
| Dashboard cannot be reached during setup | Use the SSH tunnel to the Docker host; the initial listener is loopback-only. |
| Proxy returns 403 | Check access mode, hostname, forwarded headers, and the configured app URL. |
| Proxy returns 502 or backend is down | Check container logs, port conflicts, backend address, and host firewall. |
| Data appears missing after redeployment | Check that the original volume names and mount paths are still used. |
| Permission denied on storage | Check directory ownership for UID/GID `10001:10001`. |
| An optional integration is reported missing | `finance doctor` also checks optional integrations; configure or disable those as appropriate. |
| No image for the host platform | Published builds currently target `linux/amd64`. |

Report container build or packaging issues in [this repository's issue tracker](https://github.com/darkrobon-ops/hermes-finance-image/issues). Report application behavior through the [upstream project](https://github.com/apelabs-dev/hermes-finance), including the source commit and relevant redacted logs. Keep credentials and personal financial information out of issue reports.

## Building or maintaining a separate image

To build locally, pass a reviewed upstream release tag or full commit SHA:

```bash
docker build --pull --build-arg HERMES_REF=UPSTREAM_REF -t hermes-finance:local .
```

Replace `UPSTREAM_REF` with an existing ref. Without an override, the Dockerfile uses its pinned minimum commit. Optional dependencies or additional executables require changes to the image recipe.

To publish under another account, copy or fork this repository, enable Actions, and run the publishing workflow on `main`. It derives the registry path from the repository owner and name and uses the workflow's `GITHUB_TOKEN` with package write permission. Scheduled workflows may need enabling after a fork. Newly created packages are private by default; configure package visibility or registry credentials before others pull them. Update the image reference in the deployment example to the new registry path.

## Credits and license

Application development and documentation belong to the [Hermes Finance upstream project](https://github.com/apelabs-dev/hermes-finance). The application is licensed under [AGPL-3.0-or-later](https://github.com/apelabs-dev/hermes-finance/blob/main/LICENSE).

For the exact application source in an image, read its source-commit tag or `org.opencontainers.image.revision` label and open that commit in the upstream repository. This repository provides the container build recipe, deployment example, and publishing workflow.

