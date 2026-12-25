# Despensa Virtual

A small Rails app to track a home pantry: what is at home, how much, and until when. It runs on a computer at home and is used from an Android phone's browser. No login, no cloud, no AI. The UI is in Brazilian Portuguese.

- What we are building: the v1 spec in [issue #2](https://github.com/lsolagc/despensa_virtual/issues/2).
- Domain words (Product, Batch, Restock...): [GLOSSARY.md](GLOSSARY.md).
- Why things are the way they are: [docs/adr/](docs/adr/).

## Stack

Rails 8.1 on Ruby 4.0, Hotwire (Turbo + Stimulus) with importmap, Propshaft, SQLite for the app and for Solid Queue, Solid Cache and Solid Cable. No Node.js and no database server needed.

## Run it locally

You need Ruby 4.0.10 (see `.ruby-version`; on Windows use [RubyInstaller](https://rubyinstaller.org/) or WSL).

```sh
bin/setup      # installs gems, creates the SQLite databases, starts the server
bin/dev        # starts the server again later
```

Reading Receipts also needs ZXing's command line reader: `sudo apt-get install zxing-cpp-tools` on Debian, Ubuntu and WSL. The Docker image has it.

Open http://localhost:3000. On Windows without WSL, prefix the scripts with `ruby`, for example `ruby bin/setup`.

## Run it at home (Docker + Tailscale)

The home server runs the production image with Docker Compose and the phone reaches it over Tailscale with HTTPS (ADR 0001):

```sh
docker compose up -d --build   # app on http://localhost:3000, data in the despensa_storage volume
tailscale serve --bg localhost:3000
```

The step-by-step guide for the human parts (Docker Desktop, Tailscale on the PC and phone, backup and restore) is in Portuguese: [docs/rodar-em-casa.md](docs/rodar-em-casa.md).

- There is no `credentials.yml.enc` and no master key. The only production secret, `secret_key_base`, is generated on first boot into `storage/secret_key_base` (inside the volume) by `config/environments/production.rb`. Setting `SECRET_KEY_BASE` overrides it.
- The container listens only on `127.0.0.1`; Tailscale Serve terminates HTTPS and forwards to it, so the app keeps `force_ssl` on and exempts only `localhost`, for use on the PC itself.
- Solid Queue runs inside Puma (`SOLID_QUEUE_IN_PUMA`), so one container is enough.
- CI builds and smoke-tests the image on amd64 and arm64 (the `docker` job).

## Tests

```sh
bin/rails test          # unit and integration tests
bin/rails test:system   # browser tests in headless Chrome/Chromium
bin/rubocop             # style (Rails omakase)
bin/ci                  # everything CI runs: style, security scans and both test suites
```

- System tests drive Chrome or Chromium through [Cuprite](https://github.com/rubycdp/cuprite), so no chromedriver is needed. They look for Chrome on the `PATH`; set `BROWSER_PATH` to point at another binary. When running as root (containers, CI), set `CI=1` to start the browser without its sandbox.
- [WebMock](https://github.com/bblimke/webmock) blocks every real HTTP request in tests. Stub external services (such as Open Food Facts) explicitly.

GitHub Actions runs the same checks on every push and pull request (`.github/workflows/ci.yml`).

## License

GPL-3.0, see [LICENSE](LICENSE).
