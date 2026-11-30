# Nekotail — Cat-as-a-Service

A private cat playground for your tailnet. Built with Astro, the standalone server adapter, and the Bun runtime, served through Tailscale Serve. Bundled pictures and seven real meow recordings keep the cat content independent of external APIs.

## Run

Requires Bun 1.4.4+, and Tailscale for tailnet hosting.

```sh
bun install --frozen-lockfile
bun run dev
```

Development: http://127.0.0.1:4321

```sh
bun run check
bun test
bun run build
bun run start
```

## Run with Docker

```sh
docker pull ghcr.io/pruven/nekotail:latest
docker run --rm -p 127.0.0.1:4321:4321 ghcr.io/pruven/nekotail:latest
```

Open http://127.0.0.1:4321. The image includes the Astro app and its bundled media.

The [Docker workflow](.github/workflows/docker.yml) builds and smoke-tests the image on pushes to `main` and manual runs. Successful runs on `main` publish the tested image to GHCR as `latest` and `sha-<full-commit-sha>`. Enable the [Blacksmith GitHub App](https://docs.blacksmith.sh/introduction/quickstart) for this repository so GitHub Actions can start the Blacksmith runner. Publishing uses the automatic `GITHUB_TOKEN`; no extra secret is required.

After the first publication, open the `nekotail` package under the repository owner's Packages tab and set **Package settings → Change visibility → Public** to allow pulls without signing in. GHCR packages start private even when the repository is public. See [GitHub's package visibility documentation](https://docs.github.com/en/packages/learn-github-packages/configuring-a-packages-access-control-and-visibility).

To build locally instead, run `docker build -t nekotail .` and use `nekotail` as the image name.

To host the container on your tailnet, start it with a restart policy and enable Tailscale Serve on the host. Keep the published application port bound to loopback when enabling `TRUST_TAILSCALE_PROXY`.

```sh
docker run -d --name nekotail --restart unless-stopped \
  -p 127.0.0.1:4321:4321 -e TRUST_TAILSCALE_PROXY=1 ghcr.io/pruven/nekotail:latest
tailscale serve --bg 4321
```

Running containers do not automatically pick up new `latest` images. To update, pull the image and recreate the container with the same settings:

```sh
docker pull ghcr.io/pruven/nekotail:latest &&
  docker rm -f nekotail &&
  docker run -d --name nekotail --restart unless-stopped \
    -p 127.0.0.1:4321:4321 -e TRUST_TAILSCALE_PROXY=1 ghcr.io/pruven/nekotail:latest
```

Tailscale Serve provides access and device-based cat assignments. The app’s connection panel inside Docker displays the local-host fallback because its Tailscale status check runs inside the container.

## Host on your tailnet

```sh
bun run build
bash scripts/install-service.sh
tailscale serve --bg 4321
```

The installer creates and enables a systemd **user** service, with automatic restart on failure. It starts with your user session after reboot. To keep user services running while logged out, enable lingering separately with `loginctl enable-linger "$USER"` if needed. The machine must remain powered on and connected to Tailscale. Serve might require enabling HTTPS in your Tailscale admin console; follow its CLI instructions.

The server listens only on `127.0.0.1`. `TRUST_TAILSCALE_PROXY=1` is enabled by the user service so the final `X-Forwarded-For` address appended by Serve identifies each device. Never enable this variable behind an untrusted proxy or expose the application port directly. This identity is for cat assignment; access is enforced by Tailscale’s policy. Local browsers use an HTTP-only cookie instead. Different devices have different stable identity IDs; photos come from a shared 150-photo collection and can repeat across devices. The original six resident assignments stay stable when the random collection grows. No device registry or database is required.

```sh
systemctl --user status nekotail
systemctl --user restart nekotail
journalctl --user -u nekotail
```

After code changes, rebuild and restart. To stop: `systemctl --user disable --now nekotail` and `tailscale serve --https=443 off` (the latter removes the machine's port 443 Serve route).

## Endpoints

| Endpoint | Response |
| --- | --- |
| `GET /api/cat` | Device’s assigned cat, mood, picture URL, and anonymous device ID |
| `GET /api/cat?random=1` | Random cat; optional `exclude=Miso` avoids an immediate repeat |
| `GET /api/meow` | Random bundled meow, `audio/ogg`; `?exclude=voice-id` avoids the last voice, `?voice=voice-id` selects one; response includes `X-Meow-Voice` |
| `GET /api/status` | Random cat status JSON with the actual HTTP status |
| `GET /api/status?code=418` | A chosen status; 200, 201, 400, 401, 403, 404, 418, 429, 500, 503 supported |
| `GET /api/network` | Host connection status and online peer count; cached for 15 seconds |

Intentional 4xx/5xx cat responses are successful playground interactions. Invalid codes return 400. Identity responses disable shared caching. Favorites are stored only in browser localStorage. The main view shows the photograph and two actions beneath it. Icon controls provide pictures, meows, HTTP cats, favorites, and downloads; the menu contains your assigned cat, API reference, connection details, and credits. The meow button selects a different recording each time, including through Surprise me. The space bar always serves another picture. Fonts use the system font stack.

## Assets

150 bundled cat photographs: the original 24 from Unsplash and 126 Wikimedia Commons portraits. Unsplash images use the [Unsplash license](https://unsplash.com/license); Commons images retain their individual Creative Commons or public-domain licenses. Photographer names, source pages, licenses, and thumbnail details are recorded in [public/cats/sources.json](public/cats/sources.json) and displayed at `/photo-credits`, linked from the app’s Credits menu. The images are bundled locally; serving a cat does not contact either source.

Seven distinct real meow recordings from Wikimedia Commons, bundled locally as Ogg Vorbis. New clips are limited to eight seconds and volume-normalized; Silas’s original recording remains unmodified at `/meow.ogg`. Full recorder credits, source links, licenses, and changes are recorded in [public/meows/sources.json](public/meows/sources.json) and displayed at `/audio-credits`, which also provides playback and downloads. Each recording retains its original license. Lucide icons: ISC license.

Implementation references: [Astro Node adapter](https://docs.astro.build/en/guides/integrations-guide/node/), [Tailscale Serve](https://tailscale.com/docs/features/tailscale-serve).

Bun manages dependencies, runs Astro development/build/check commands, runs tests, and serves the production app. `bun.lock` pins the dependency versions. The Astro Node adapter remains as the server build target and runs on Bun’s Node-compatible APIs. Migration reference: [Astro with Bun](https://bun.sh/guides/ecosystem/astro).
