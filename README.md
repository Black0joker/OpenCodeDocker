# OpenCode in Docker

Runs [OpenCode](https://opencode.ai/docs/) (V2) in a Linux container with common
development tools, and publishes its server to your machine via port mapping.

The entrypoint configures the managed background service
(`opencode service set hostname 0.0.0.0`, port `49374`, password) and starts it
with `opencode service start`. Because `service start` detaches and returns,
the entrypoint keeps the container alive while the service runs and stops the
service cleanly on `docker stop`.

## Files

| File | Purpose |
| --- | --- |
| `Dockerfile` | Debian Bookworm Slim + Node.js 24 LTS, dev packages, OpenCode via `curl -fsSL https://opencode.ai/v2/install \| bash` |
| `docker-entrypoint.sh` | Sets service host/port/password, runs `opencode service start`, keeps container alive |
| `docker-compose.yml` | Port mapping, environment, persistent volumes, workspace mount |
| `.env.example` | Template for password, host port, optional API keys |
| `workspace/` | Your code; mounted at `/workspace` inside the container |

Packages installed: `git`, `curl`, `wget`, `openssh-client`, `gnupg`, `jq`,
`unzip`, `zip`, `xz-utils`, `less`, `nano`, `vim-tiny`, `procps`, `sudo`,
`build-essential`, `pkg-config`, `python3`, `pip`, `venv`, `ripgrep`, `fd`
(`fd-find`), `fzf`, plus Node.js 24 and npm from the base image.

## Quick start

1. Create `.env` and set a real password:

   ```powershell
   Copy-Item .env.example .env
   notepad .env
   ```

   (Linux/macOS: `cp .env.example .env && nano .env`.)

2. Optional: add provider API keys to `.env` (for example
   `ANTHROPIC_API_KEY=...`). They are passed into the container and inherited by
   the background service. Alternatively log in interactively later:

   ```powershell
   docker compose exec opencode opencode auth login
   ```

3. Build and start:

   ```powershell
   docker compose up -d --build
   ```

   This publishes `127.0.0.1:49374` on your machine to port `49374` in the
   container (host-only; not exposed to your LAN).

4. Connect from your machine:

   - **Pairing link (browser or OpenCode app):**

     ```powershell
     docker compose exec opencode opencode pair
     ```

     Open the printed `http://127.0.0.1:49374/auth/connect/...` link in your
     browser on the host. The link works once and expires after 5 minutes.

   - **Direct URL:** open <http://localhost:49374> and enter `OPENCODE_PASSWORD`.

   - **CLI or desktop app on the host:** run
     `opencode --server http://localhost:49374` with `OPENCODE_PASSWORD` set in
     your shell, or paste the pairing link into the app's server address field.

5. Put your project in `./workspace` (or change the bind mount in
   `docker-compose.yml` to your project path). It appears at `/workspace`
   inside the container, which is also the working directory.

Useful commands:

```powershell
docker compose logs -f opencode                  # view entrypoint/service logs
docker compose exec opencode opencode service status
docker compose exec -it opencode opencode        # TUI inside the container
docker compose stop                              # graceful stop (stops the service)
docker compose down                              # remove container/network (volumes kept)
docker compose up -d --build                     # rebuild after changing Dockerfile / OPENCODE_VERSION
```

## Persistence

- `opencode-data` -> `/root/.local/share/opencode`: database and sessions.
- `opencode-config` -> `/root/.config/opencode`: global config, auth, and
  managed service settings.
- `./workspace` -> `/workspace`: your project files (bind mount).

Session data survives image rebuilds because it lives in the named volumes.
If you change the OpenCode version, rebuild with `docker compose build --no-cache`
or set `OPENCODE_VERSION=2.6.7` in `.env`.

## Notes

- **Why not just `opencode service start` as the container command?** It starts
  a background daemon and exits, which would immediately stop the container.
  The entrypoint handles this and stays in the foreground.
- **Official Docker recommendation:** OpenCode's docs suggest a foreground
  `opencode serve --hostname 0.0.0.0 --port 4096` for containers. This setup
  uses `opencode service start` as requested; if you prefer `serve`, uncomment
  the `command:` line in `docker-compose.yml` (the entrypoint then execs it
  directly).
- **Different host port:** if you change `OPENCODE_HOST_PORT`, pairing links
  print port `49374`, so run
  `docker compose exec opencode opencode pair --url http://localhost:<HOST_PORT>`
  or simply use <http://localhost:<HOST_PORT>> with the password.
- **LAN access:** change the port mapping to `"49374:49374"` only if you
  understand the risk; use a strong `OPENCODE_PASSWORD`.
- **Proxies:** `HTTP_PROXY`, `HTTPS_PROXY`, `NO_PROXY`, and `NODE_EXTRA_CA_CERTS`
  from your environment are passed in and persisted for the managed service.
  Inside the container `127.0.0.1` is the container itself; use
  `http://host.docker.internal:<port>` for a proxy running on the host.
- **Security:** the port is bound to `127.0.0.1` by default and API requests
  require the password (verified: unauthenticated requests get `401`).
