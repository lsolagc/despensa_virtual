# SQLite as the database

The user knows Postgres better, but we chose SQLite: one user on one home machine needs no database server, the whole Pantry is one file to back up or move to a Raspberry Pi, and it is the Rails 8 default (Solid Queue, Cache and Cable run on it with no extra services).

## Considered Options

- **Postgres**: works just as well, but adds a server to install, run and upgrade on the home machine for no gain at this scale.
