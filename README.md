# Koloq samples 🚀

Welcome to the **Koloq samples** repository, the official showcase of real-world applications and tools demonstrating the power, expressiveness, and standard library coverage of the **Koloq** programming language.

Every project in this repository is designed as a complete, fully architected, tested, and documented application, serving as both an implementation reference and practical tooling for the Koloq ecosystem.

---

## 📂 Projects Overview & Quick Reference

| Project | Type | Description | Key Modules |
|---|:---:|---|---|
| **[Money](Money/)** | TUI (MDI) | Personal finance manager with movable windows, multi-currency, and 5-language internationalization | `tui`, `term`, `locale`, `i18n`, `encoding.json`, `fs`, `datetime` |
| **[Vault](Vault/)** | CLI Tool | Zero-Knowledge secrets and password manager with Argon2id, AEAD, Ed25519 signatures, and SQLite | `crypto`, `db`, `uuid`, `cli`, `term`, `encoding.json`, `math` |
| **[Monitor](Monitor/)** | Server / TUI | Real-time system monitoring daemon, WebSocket broadcaster, web dashboard, and console `top` | `sys`, `process`, `net.http`, `net.websocket`, `template`, `signal`, `term` |
| **[Probe](Probe/)** | CLI Tool | Modern HTTP/REST client, TLS certificate auditor, and API latency benchmark engine | `net.http`, `net.tls`, `net.url`, `encoding.json`, `stats`, `term`, `cli` |
| **[Broker](Broker/)** | Server / CLI | Distributed lock-free message broker and Actor Pub/Sub FIFO queue server | `vm.actor`, `net`, `encoding.binary`, `hash`, `signal`, `cli` |
| **[Notes](Notes/)** | Server / CLI | Per-user notes for assistants: an MCP server protected by OAuth 2.1, its command-line client and an agent, with a Keycloak realm | `mcp`, `net.oauth`, `crypto.jwt`, `ai`, `db`, `crypto.cipher`, `crypto.kdf`, `appdata`, `cli` |

---

## 📖 Comprehensive User Manuals

Below is the user manual for each application in the repository.

---

### 1. 💶 Money — Personal Finance Manager (MDI Terminal UI)

`Money` provides a desktop-style windowed personal finance interface running entirely inside your terminal. It supports multi-account ledgers, monthly budget variance tracking, scheduled bills, financial analytics, and on-the-fly language switching across 5 languages.

#### 🚀 How to Launch
```bash
# Using the helper script (builds, then runs; the heap the app needs is declared in its koloq.toml)
./Money/run.sh

# Or using koloq
koloq run -p money
```

#### ⌨️ Keyboard Shortcuts & Window Controls
| Key Combination | Action | Description |
|---|---|---|
| **`F1`** | **Help** | Opens the interactive user guide window |
| **`Ctrl+A`** | **Accounts** | Opens the Accounts balance overview window |
| **`Ctrl+L`** | **Ledger** | Opens the Transaction Ledger for the active account |
| **`Ctrl+B`** | **Budgets** | Opens the Monthly Category Budget tracker |
| **`Ctrl+P`** | **Scheduled** | Opens Scheduled & Recurring transactions |
| **`Ctrl+R`** | **Reports** | Opens Financial Reports & ASCII analytics charts |
| **`Ctrl+N`** | **New Wallet** | Opens file dialog to create a new `.money` wallet |
| **`Ctrl+O`** | **Open Wallet** | Opens file browser to load an existing `.money` wallet |
| **`Ctrl+S`** | **Save Wallet** | Saves changes to the current `.money` wallet file |
| **`F4`** | **Cascade** | Rearranges all open windows into an overlapping cascade |
| **`F5`** | **Tile** | Tiles all open windows side-by-side |
| **`Tab`** / **`F6`** | **Next Window** | Shifts focus to the next window on the desktop |
| **`Esc`** / **`Ctrl+W`** | **Close Window** | Closes the active window |
| **`Alt+X`** / **`Q`** / **`Ctrl+C`** | **Quit** | Exits Money |

#### 🖱️ Mouse & Menu Navigation
- **Menu Bar**: Press **`Alt+F`** (File), **`Alt+V`** (View), **`Alt+W`** (Windows), or **`Alt+H`** (Help), or click directly with the mouse.
- **Window Management**: Click and drag window title bars to move them; click the close button `[X]` to dismiss.
- **Forms & Tables**: Use **Up/Down arrows** or **Page Up/Down** to navigate table entries; press **Tab** or **Down arrow** to cycle through form input fields.
- **Languages**: Switch language live via **View > Languages** (choose between English, French, German, Spanish, or Japanese).

---

### 2. 🔐 Vault — Secure Secrets & Password Manager CLI

`Vault` is a Zero-Knowledge command-line password manager and cryptographic vault. It secures your credentials using Argon2id key derivation, AES-256-GCM or ChaCha20-Poly1305 authenticated encryption, and Ed25519 digital signatures, storing records in local SQLite databases.

#### 🚀 How to Launch
```bash
./Vault/run.sh <subcommand> [options]
```

#### 🛠️ Common Operations & Workflows

##### 1. Initialize a New Vault
```bash
# Initialize with AES-256-GCM (prompts interactively for master password)
./Vault/run.sh init --vault my_vault.vault --cipher aes

# Or initialize with ChaCha20-Poly1305
./Vault/run.sh init --vault my_vault.vault --cipher chacha

# Inspect vault status and cipher suite
./Vault/run.sh status --vault my_vault.vault
```

##### 2. Store and Retrieve Secrets
```bash
# Add a new secret entry
./Vault/run.sh add --vault my_vault.vault \
  -t "GitHub" -u "alice" -p "Str0ngP@ssw0rd!" -U "https://github.com" -f "Dev"

# Retrieve secret (password masked by default for shoulder-surfing safety)
./Vault/run.sh get --vault my_vault.vault -i "GitHub"

# Reveal plaintext password
./Vault/run.sh get --vault my_vault.vault -i "GitHub" -s

# List all stored secrets (optional filter by keyword)
./Vault/run.sh list --vault my_vault.vault -q "Git"
```

##### 3. Password Generation & Diceware Passphrases
```bash
# Generate high-entropy alphanumeric password (length 24)
./Vault/run.sh generate -l 24

# Generate 5-word Diceware mnemonic passphrase
./Vault/run.sh generate --passphrase --words 5 --separator "-" --capitalize

# Generate a 32-byte hexadecimal API token
./Vault/run.sh generate --token --token-bytes 32 --token-format hex
```

##### 4. Security Audit & Password Rotation
```bash
# Run vault-wide audit for weak and reused passwords
./Vault/run.sh audit --vault my_vault.vault

# Rotate a password (automatically archives former versions in history)
./Vault/run.sh edit --vault my_vault.vault -i "GitHub" -p "NewRotatedP@ss#2026"

# View password rotation history
./Vault/run.sh history --vault my_vault.vault -i "GitHub" -s
```

##### 5. Digitally Signed Backups
```bash
# Export an Ed25519 digitally signed JSON backup
./Vault/run.sh export --vault my_vault.vault -o backup.vault.bak

# Import and verify signature
./Vault/run.sh import --vault restored.vault -f backup.vault.bak
```

---

### 3. ⚡ Monitor — Real-Time System Monitoring & Telemetry Daemon

`Monitor` is a telemetry collection server, real-time WebSocket broadcaster, and interactive terminal console monitor (`top`). It tracks host hardware metrics, CPU load, memory utilization, filesystem occupancy, and top consumer processes.

#### 🚀 How to Launch
```bash
./Monitor/run.sh <subcommand> [options]
```

#### 🛠️ Available Modes & Workflows

##### 1. Start the HTTP & WebSocket Web Server (`serve`)
```bash
# Start on default ports (HTTP: 8080, WebSocket: 8081)
./Monitor/run.sh serve

# Custom host and ports
./Monitor/run.sh serve -H 0.0.0.0 -p 9000 -w 9001
```
Open **`http://localhost:8080`** in any modern web browser to interact with the live telemetry dashboard featuring animated charts, load gauges, and process tables.

##### 2. Interactive Terminal Dashboard (`top`)
```bash
# Launch interactive terminal monitor (1s refresh, auto theme detection)
./Monitor/run.sh top

# Custom refresh interval (e.g., 500ms) with light terminal theme
./Monitor/run.sh top -i 500 -t light
```
- Press **`q`** or **`Ctrl+C`** to exit.
- Press **`r`** to force an immediate telemetry refresh.

##### 3. One-Shot Telemetry Snapshot (`snapshot`)
```bash
# Output formatted console tables
./Monitor/run.sh snapshot

# Target a specific filesystem mount point
./Monitor/run.sh snapshot -d /Volumes/Data

# Export raw JSON output (ideal for automation and scripts)
./Monitor/run.sh snapshot --json
```

##### 4. Alert Threshold Evaluation (`alert-check`)
```bash
# Evaluate against default thresholds (CPU 85%, RAM 90%, Disk 90%)
./Monitor/run.sh alert-check

# Custom warning thresholds
./Monitor/run.sh alert-check --cpu 75 --mem 80 --disk 85

# Render HTML alert card for triggered events
./Monitor/run.sh alert-check --cpu 10 --html
```

##### 5. Self-Diagnostics (`test-run`)
```bash
./Monitor/run.sh test-run
```

---

### 4. 🌐 Probe — HTTP Client, TLS Inspector & Benchmarking Tool

`Probe` is an ergonomic command-line HTTP/REST client, TLS certificate auditor, and API latency benchmarking utility inspired by tools like HTTPie, curl, and wrk.

#### 🚀 How to Launch
```bash
./Probe/run.sh <subcommand> [options] <url>
```

#### 🛠️ Available Modes & Workflows

##### 1. Execute Styled HTTP Requests (`req`)
```bash
# Simple GET request with auto-formatted JSON body and status badge
./Probe/run.sh req https://httpbin.org/get

# POST request with custom header and JSON body
./Probe/run.sh req -m POST https://httpbin.org/post \
  -H "Content-Type: application/json" \
  -d '{"client": "probe", "version": "0.1.0"}'

# Basic Authentication (auto Base64-encoded)
./Probe/run.sh req https://httpbin.org/basic-auth/user/passwd -a "user:passwd"

# Bearer Token
./Probe/run.sh req https://httpbin.org/bearer -b "my_jwt_token"

# Insecure mode (skip TLS certificate verification)
./Probe/run.sh req https://localhost:8443/api -k

# Verbose output (displays request headers and details)
./Probe/run.sh req https://httpbin.org/get -v

# Output full response summary as raw JSON
./Probe/run.sh req https://httpbin.org/get -j
```

##### 2. Benchmark Endpoint Latency (`bench`)
```bash
# Default benchmark (50 requests)
./Probe/run.sh bench https://httpbin.org/get

# Custom benchmark with 20 requests, 3 warmup requests, and 3000ms timeout
./Probe/run.sh bench https://httpbin.org/get -c 20 -w 3 -t 3000
```
**Sample Benchmark Output:**
```
Probe Benchmark Summary
Target URL:   https://httpbin.org/get
Requests:     20  (Success: 20, Failed: 0)
Total Time:   4210.15 ms
Throughput:   4.75 req/sec

Status Codes:
  [200]: 20 (100.0%)

Latency Distribution:
  min:       185.12 ms
  mean:      205.40 ms
  p50 (med): 198.65 ms
  p90:       235.10 ms
  p95:       248.80 ms
  p99:       262.15 ms
  max:       265.40 ms
  stddev:    21.30 ms
```

##### 3. TLS Certificate Inspection (`cert`)
```bash
# Inspect certificate for a public host
./Probe/run.sh cert https://github.com

# Inspect custom port with self-signed certificate support
./Probe/run.sh cert https://192.168.1.50:8443 -k
```
**Sample TLS Output:**
```
TLS / X.509 Certificate Details
Subject CN:  github.com  [VALID]
Issuer:      CN=DigiCert Global G2 TLS RSA SHA256 2020 CA1,O=DigiCert Inc,C=US
Valid From:  2026-03-01T00:00:00+00:00
Valid Until: 2027-03-15T23:59:59+00:00  [149 days remaining]
SAN:         dns:github.com, dns:www.github.com
Fingerprint: a1b2c3d4...
Protocol:    TLSv1.3
Cipher:      TLS_AES_256_GCM_SHA384
```

##### 4. Internal Diagnostics (`test-run`)
```bash
./Probe/run.sh test-run
```

---

### 5. 🎭 Broker — Distributed Message Broker & Actor Pub/Sub Server

`Broker` is a high-performance message broker combining Actor Pub/Sub topic routing with competing-consumer FIFO queues. It uses a binary framed wire protocol (`Frame`) protected by CRC32 checksums, with actor workers supervised under declarative policies (`runtime/*.actor`).

#### 🚀 How to Launch
```bash
./Broker/run.sh <subcommand> [options]
```

#### 🛠️ Common Operations & Workflows

##### 1. Start the Broker Server
```bash
# Start broker listening on default port 9092
./Broker/run.sh server

# Or bind to a custom host and port
./Broker/run.sh server --host 127.0.0.1 --port 9092
```

##### 2. Publish Messages
```bash
# Publish event to a hierarchical topic
./Broker/run.sh pub --topic "sensors/living/temp" --message "21.5C" --qos 1

# Publish task payload into a FIFO queue
./Broker/run.sh pub --topic "queue://jobs" --message "{\"task_id\":101}"
```

##### 3. Subscribe & Consume
```bash
# Subscribe with wildcard (+ for single-level, # for multi-level)
./Broker/run.sh sub --topic "sensors/#" --count 5

# Competing consumer: pop and ACK items from a queue
./Broker/run.sh sub --topic "queue://jobs" --count 1
```

##### 4. Live Inspection & High-Throughput Benchmarks
```bash
# Inspect broker connectivity and ping latency
./Broker/run.sh top

# Run in-memory actor & binary codec benchmark (e.g. 5,000 iterations)
./Broker/run.sh bench --count 5000

# Run internal diagnostic test suite
./Broker/run.sh test-run
```

---

### 6. 🗒️ Notes — Notes for Assistants: an MCP Server Protected by OAuth 2.1

`Notes` keeps each user's notes behind a Model Context Protocol server. Assistants and its own command line sign their user in at an identity provider (a Keycloak realm is provided) and work on that user's notes only.

#### 🚀 How to Launch
```bash
./Notes/run.sh <subcommand> [options]
```

#### 🛠️ Available Modes & Workflows
```bash
# Serve the notes for the tokens of an identity provider (see Notes/README.md for Keycloak)
./Notes/run.sh serve --issuer http://127.0.0.1:8180/realms/notes

# Sign in with the browser (or with a code typed on another device), then take notes
./Notes/run.sh login
./Notes/run.sh login --device
./Notes/run.sh add "Ship the release on Friday"
./Notes/run.sh find release
./Notes/run.sh list

# Let an assistant note something down with the server's tools
./Notes/run.sh agent "Call the dentist"

# Revoke the token and forget the session
./Notes/run.sh logout

# A local MCP server for one user, without OAuth, for an assistant that starts it
./Notes/run.sh serve --stdio
```

---

## 🗺️ Roadmap & Proposed Projects

To continue expanding standard library coverage, the following projects are planned for future development:

---

### 7. 📦 `Archive` — Incremental Backup & Archive Utility
*An intelligent backup tool featuring content deduplication, block hashing, and multi-format compression.*
* **Objective**: Demonstrate file system watching, high-performance compression, and relational metadata indexing.
* **Features**: Live tree monitoring (`fs.watch`), cryptographic block hashing (SHA-256, xxHash64), Tar/Zip/Gzip archives, SQLite catalog.
* **Target Modules**: `fs`, `fs.watch`, `compress`, `hash`, `db`, `datetime`, `cli`.

---

## 📊 Standard Library Coverage Matrix

| Standard Module | Money | Vault | Monitor | Probe | Broker | Notes | Archive |
|---|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| `tui` | ✅ | | | | | | |
| `term` | ✅ | ✅ | ✅ | ✅ | | | |
| `locale` | ✅ | | | | | | |
| `i18n` | ✅ | | | | | | |
| `fs` / `path` | ✅ | ✅ | | | | ✅ | ✅ |
| `fs.watch` | | | | | | | ✅ |
| `io` | ✅ | ✅ | | | | ✅ | ✅ |
| `datetime` | ✅ | | ✅ | ✅ | | | ✅ |
| `crypto` (kdf, cipher, sign) | | ✅ | | | | ✅ | |
| `uuid` | | ✅ | | | | | |
| `cli` | | ✅ | ✅ | ✅ | | ✅ | ✅ |
| `db` (SQLite) | | ✅ | | | | ✅ | ✅ |
| `sys` | | | ✅ | | | | |
| `process` | | | ✅ | | | | |
| `net.http` | | | ✅ | ✅ | | ✅ | |
| `net.websocket` | | | ✅ | | | | |
| `net.tls` | | | | ✅ | | | |
| `net.socket` | | | | | ✅ | | |
| `template` | | | ✅ | | | | |
| `vm.actor` | | | | | ✅ | | |
| `encoding.json` | ✅ | ✅ | ✅ | ✅ | | ✅ | |
| `encoding.yaml` / `.xml` | | | | ✅ | | | |
| `encoding.binary` | | | | | ✅ | | |
| `stats` | | | | ✅ | | | |
| `compress` | | | | | | | ✅ |
| `hash` | | | | | ✅ | | ✅ |
| `log` | | | | | ✅ | | |
| `signal` | | | ✅ | | ✅ | | |
| `mcp` | | | | | | ✅ | |
| `net.oauth` / `crypto.jwt` | | | | | | ✅ | |
| `ai` | | | | | | ✅ | |
| `appdata` | ✅ | ✅ | | | | ✅ | |

---

## 🧪 Running Workspace Tests

To execute tests for all workspace packages at once, with the Koloq toolchain on PATH (koloq, kqvm):

```bash
# Run all test suites across all packages
koloq test
```

Or test individual packages:
```bash
koloq test -p money
koloq test -p vault
koloq test -p monitor
koloq test -p probe
koloq test -p broker
koloq test -p notes
```

## License

These samples are licensed under either of the [MIT license](LICENSE-MIT) or the
[Apache License, Version 2.0](LICENSE-APACHE), at your option. Copyright (c) 2026
Koloq contributors. Which license each file is under: its header, or
[`REUSE.toml`](REUSE.toml).
