# Notes

**Notes** keeps each user's notes behind an MCP server, written entirely in [Koloq](https://github.com/koloq-lang). An assistant (Claude Code, an IDE, an agent) connects to it and reads or writes the notes of the person it works for, and of nobody else: the server is protected by **OAuth 2.1**, as the Model Context Protocol asks of a server shared over HTTP (authorization, revision 2026-07-28).

It is one program with three roles:

- **The server** (`notes serve`): the MCP tools `add_note`, `find_notes` and `delete_note` over a SQLite database, each call on the notes of the user whose access token it carries.
- **The client** (`notes login`, `add`, `find`, `list`, `delete`, `logout`): a command-line tool that signs its user in, with the browser or with a code typed on another device, and keeps the session between commands.
- **An assistant** (`notes agent`): an agent loop whose tools are the server's.

The authorization server is not part of Notes: it is your identity provider. A ready-made **Keycloak** realm comes with the sample.

---

## Key Features

- **An MCP server protected by OAuth 2.1** (`mcp`, `net.oauth`):
  - Every request needs an access token of the identity provider, issued for this server (its audience), with `notes:read`; `add_note` and `delete_note` need `notes:write`.
  - The server publishes its metadata (RFC 9728) and answers `401` or `403 insufficient_scope` with the challenge a client needs to sign in.
  - The tools read who calls from the token (`mcp.access_grant`): a user never sees another user's notes.
- **A client that finds its own way**:
  - `login` asks the server where to sign in (`mcp.discover_auth`), then runs the authorization code flow with PKCE in the browser, or the device flow (`--device`) for a machine without one.
  - The token is renewed before it expires; a command that needs more than it was granted signs in again for the missing scope.
- **A session kept by the application** (`appdata`, `crypto.kdf`, `crypto.cipher`): the standard library stores no token. Notes keeps it in a file private to the user, encrypted with Argon2id and AES-256-GCM when `NXNOTES_PASSPHRASE` is set.
- **The same tools for a model** (`ai`): the tools of a connected MCP client are `ai.Tool`s, given to an `ai.AgentLoop` as they are.
- **A local mode**: `notes serve --stdio` is a plain MCP server for one user, without OAuth, for an assistant that starts it itself.

---

## Quick Start with Keycloak

You need a Java runtime (17 or later) and the [Keycloak](https://www.keycloak.org/downloads) archive, unpacked anywhere. No root access, no container.

**1. Start Keycloak with the Notes realm** (from Keycloak's directory):

```bash
mkdir -p data/import
cp /path/to/samples/Notes/keycloak/notes-realm.json data/import/
KC_BOOTSTRAP_ADMIN_USERNAME=admin KC_BOOTSTRAP_ADMIN_PASSWORD=admin \
  bin/kc.sh start-dev --http-port 8180 --import-realm
```

The realm `notes` has a public client `notes-cli`, the scopes `notes:read` and `notes:write`, and two users, `alice` and `bob` (their password is their name). It is a development setup: plain HTTP on `127.0.0.1`, known passwords.

**2. Serve the notes** (in another terminal):

```bash
./Notes/run.sh serve --issuer http://127.0.0.1:8180/realms/notes
```

**3. Sign in and take notes** (in a third one):

```bash
./Notes/run.sh login                 # the browser opens: sign in as alice
./Notes/run.sh add "Ship the release on Friday"
./Notes/run.sh add "Book the meeting room"
./Notes/run.sh find release
./Notes/run.sh list
./Notes/run.sh delete 2
./Notes/run.sh agent "Call the dentist"
./Notes/run.sh logout
```

---

## Commands

| Command | What it does |
|---|---|
| `serve --issuer <url> [--port 8765] [--resource <id>] [--db <file>]` | Serves the notes on `http://127.0.0.1:<port>/mcp`, for the tokens of that issuer. `--resource` is the audience the tokens must carry (by default the server's URL). `NXNOTES_ISSUER` replaces `--issuer`. |
| `serve --stdio [--db <file>]` | Serves one local user on standard input and output, without OAuth. |
| `login [--url <endpoint>] [--client <id>] [--device] [--read-only]` | Signs in to a server and saves the session. `--device` shows a code to type on another device. `--read-only` asks for `notes:read` only. |
| `whoami` | Shows the server, the client and the scopes of the session. |
| `add <text>` / `find <word>` / `list` / `delete <id>` | The notes. |
| `agent <text>` | An assistant notes something down with the server's tools. The model is scripted (`ai.testing.MockModel`): it reads the notes, adds one, and answers. A provider package (`ai.anthropic`…) gives a real model for the same loop. |
| `logout` | Revokes the token at the identity provider and forgets the session. |

| Variable | Meaning |
|---|---|
| `NXNOTES_PASSPHRASE` | Encrypts the token in the session file. The same passphrase is needed by every later command. |
| `NXNOTES_SESSION` | The session file (by default `session.json` in the data directory of `notes`). One file per user signed in. |
| `NXNOTES_ISSUER` | The issuer for `serve`. |

---

## Things to Try

**A scope asked for when it is needed.** Sign in with `login --read-only`, then `add` a note: the server answers `403 insufficient_scope`, the browser opens again for `notes:read notes:write`, and the note is added. `whoami` shows the new scopes: the session file was updated.

**Two users.** Sign in as `bob` with another session file (`NXNOTES_SESSION=/tmp/bob.json ./Notes/run.sh login`): his list is empty, and he cannot delete one of alice's notes (`no note 1`).

**A device code.** `login --device` prints an address and a code; open the address in any browser, type the code, sign in. The command line was waiting, and goes on.

**A real assistant.** The server speaks standard MCP: an assistant that supports OAuth for remote servers signs in the same way. With Claude Code, for example, `claude mcp add --transport http notes http://127.0.0.1:8765/mcp`, then authenticate from its `/mcp` menu. The assistant must be registered at the identity provider as a client of its own (its redirection address, or dynamic registration allowed for its host).

**A local assistant, without OAuth.** `claude mcp add notes-local -- kqvm /path/to/samples/target/debug/notes.kqx serve --stdio`.

---

## With Another Identity Provider

Notes needs three things of a provider (Keycloak, Microsoft Entra ID, Auth0, Okta…):

1. **Metadata** at the issuer's well-known address, announcing PKCE (`code_challenge_methods_supported` with `S256`): the client refuses to sign in otherwise.
2. **Access tokens that are JWTs** whose `aud` is the server's identifier (`serve --resource`), with the scopes `notes:read` and `notes:write` in `scope`. Where the provider reads the `resource` parameter (RFC 8707) the audience follows from it; Keycloak does not, and the realm gives the scope `notes:read` an *audience mapper* instead.
3. **A public client** whose redirection is `http://127.0.0.1/*` (any port), with the device grant if you use `--device`.

Over the network, the issuer and the server must be HTTPS: `net.oauth` accepts plain HTTP for `127.0.0.1` and `localhost` only.

---

## How It Is Built

| File | Role |
|---|---|
| [`src/store.kq`](src/store.kq) | `NoteStore`: the notes in SQLite (`db`), every query bound to an owner. |
| [`src/server.kq`](src/server.kq) | The tools and the resource; `build_server`, `bind_protected` (the verifier, the scopes, the metadata). |
| [`src/session.kq`](src/session.kq) | `Session`: the server, the client and the token on disk; `seal_text` / `open_text`. |
| [`src/client.kq`](src/client.kq) | `sign_in`, `connect` (a token source that saves each new token), `sign_out`. |
| [`src/agent.kq`](src/agent.kq) | `ask`: an agent loop over the server's tools; the scripted model. |
| [`src/cli_app.kq`](src/cli_app.kq) | The command line (`cli`). |
| [`keycloak/notes-realm.json`](keycloak/notes-realm.json) | The Keycloak realm. |

Two points of design worth reading in the code:

- **Who calls** reaches a tool with its arguments (`mcp.access_grant(args)`): the server handles the requests in an actor, and no state is shared between calls.
- **The store opens its database at the first query**: `serve_http` hands a copy of the server to the actor that serves, and each copy opens its own connection there.

## Tests

```bash
koloq test -p notes
```

The tests need no network and no identity provider: the store (`:memory:`), the session file (plain, encrypted, a wrong passphrase), and the server one message at a time, as the local user, including a grant forged by a client, which is dropped.
