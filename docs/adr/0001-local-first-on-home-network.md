# Local-first on the home network, no login

The app runs on a computer at home (first the user's Windows PC, later maybe a Raspberry Pi) and has exactly one user, so it has no accounts and no login. Nothing is hosted in the cloud: the user wants it free and private. To reach it from the phone outside home (at the market) and to get HTTPS, which browsers require for the live camera, offline mode and push notifications, the phone and the server join the same Tailscale network. The Shopping List is also cached on the phone for when there is no signal.

## Considered Options

- **Cloud hosting** (Fly.io, Render): rejected, costs money and moves household data off the home network.
- **Plain LAN over HTTP**: rejected, the browser blocks the live camera, service workers and push outside a secure context, and the phone loses the app outside the Wi-Fi.
- **Opening a port on the router**: rejected, exposes an app without login to the internet.

## Consequences

- Whoever can reach the server can use the app. Access control is the Tailscale network, not the app.
- The server must be on for the phone to sync; the offline copy of the Shopping List covers the gap.
