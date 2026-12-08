# Monitor — Real-Time System Monitoring & Telemetry Engine

`Monitor` is an infrastructure telemetry daemon, real-time Web dashboard, and interactive console monitor (`top`) built entirely in **Koloq**.

It demonstrates deep standard library capabilities across operating system introspection (`sys`, `process`), high-concurrency networking (`net.http`, `net.websocket`), template rendering (`template`), POSIX signal handling (`signal`), Actor concurrency (`Actor`), and terminal user ergonomics (`term`, `cli`).

---

## 1. Key Features

- **System Metric Collection (`sys`, `process`)**:
  - Hardware probing: Hostname, OS name, CPU core count, system page size, physical RAM and swap usage.
  - Filesystem inspection: Disk capacity, free space, and percentage used for any mount point.
  - Process table extraction: Top memory and CPU consumer processes with cross-platform localized decimal parsing.
- **Embedded Web Server & Real-Time Dashboard (`net.http`, `net.websocket`)**:
  - Built-in HTTP server distributing an embedded single-page application (SPA).
  - WebSocket full-duplex streaming broadcasting JSON telemetry frames to all connected browser clients.
  - Clean Actor-based lifecycle coordination for non-blocking broadcasts.
- **Interactive Terminal Monitor (`top`)**:
  - Live console dashboard inspired by `htop` / `top`.
  - ANSI visual progress bars and colored load gauges.
  - Automatic adaptation to both dark and light terminal backgrounds (`term.is_light_background()`).
- **Rule-Based Alert Engine (`template`)**:
  - Configurable thresholds for CPU load, RAM utilization, and disk exhaustion.
  - Compiles HTML alert notifications using standard `template` engine with secure context escaping.
- **Graceful Termination (`signal`)**:
  - Asynchronous interception of `SIGINT` and `SIGTERM` via dedicated Actor coordination.

---

## 2. Standard Koloq Modules Used

| Module | Purpose in Monitor |
|---|---|
| `sys` | Hardware & kernel introspection (`cpu_count`, `memory_info`, `disk_usage`, `process_id`) |
| `process` | Subprocess execution (`ps` command) with controlled environment variables |
| `net.http` | Embedded HTTP server, REST API routing (`/api/v1/*`), static dashboard serving |
| `net.websocket` | Multi-client full-duplex WebSocket server (`WebSocketBroadcaster`) |
| `template` | HTML alert template engine with contextual escaping |
| `signal` | Asynchronous Actor-based signal handling for clean shutdown |
| `term` | Interactive TTY dashboard (`top`), ANSI bar gauges, color theme resolution |
| `cli` | Command parser with subcommands (`serve`, `top`, `snapshot`, `alert-check`, `test-run`) |
| `time` & `datetime` | Sampling intervals, monotonic timings, and ISO-8601 UTC timestamps |
| `encoding.json` | Telemetry frame serialization and client communication payloads |

---

## 3. User Manual & CLI Guide

### 3.1 Launching the Web Telemetry Server (`serve`)

Starts the HTTP server and the real-time WebSocket telemetry broadcaster:

```bash
# Start server on default ports (HTTP: 8080, WebSocket: 8081)
./Monitor/run.sh serve

# Custom host and ports
./Monitor/run.sh serve -H 0.0.0.0 -p 9000 -w 9001
```

Once running, navigate to **`http://localhost:8080`** in your browser to view the real-time telemetry dashboard with animated charts and process tables.

---

### 3.2 Running the Interactive Terminal Dashboard (`top`)

Runs a live, refreshing console monitor directly inside your terminal:

```bash
# Default interactive mode (1 second refresh, auto theme)
./Monitor/run.sh top

# Custom refresh interval in milliseconds (e.g., 500ms)
./Monitor/run.sh top -i 500

# Run for a fixed number of iterations (e.g., 10 iterations)
./Monitor/run.sh top -c 10

# Force dark or light terminal theme
./Monitor/run.sh top -t light
./Monitor/run.sh top -t dark
```

**Controls inside `top`:**
- Press **`q`** or **`Ctrl+C`** to exit.
- Press **`r`** to force an immediate refresh.

---

### 3.3 One-Shot Telemetry Snapshot (`snapshot`)

Captures system metrics at a single point in time and outputs human-readable tables or raw JSON (suitable for scripting and CI/CD pipelines):

```bash
# Print formatted console summary
./Monitor/run.sh snapshot

# Target a specific filesystem mount point
./Monitor/run.sh snapshot -d /Volumes/Data

# Export raw JSON output
./Monitor/run.sh snapshot --json
```

**Sample Output:**
```
================================================================================
 Monitor Snapshot — Host: workstation-01 [Darwin]
================================================================================
 Timestamp (UTC) : 2026-10-17T06:00:00Z
 CPU Cores       : 8
 CPU Load        : 14.2%
 RAM Total       : 16 GiB (48.5% used)
 Disk Path       : / (62.1% used)
 Top Processes   :
   PID 1420 | CPU 12.1% | MEM 4.2% | user | probe
   PID 812  | CPU 3.4%  | MEM 2.1% | user | code
================================================================================
```

---

### 3.4 Threshold Checking & Alerts (`alert-check`)

Evaluates current system metrics against warning and critical thresholds:

```bash
# Run alert evaluation with default thresholds (CPU 85%, RAM 90%, Disk 90%)
./Monitor/run.sh alert-check

# Customize threshold percentages
./Monitor/run.sh alert-check --cpu 75 --mem 80 --disk 85

# Render HTML alert card for notification dispatch
./Monitor/run.sh alert-check --cpu 10 --html
```

---

### 3.5 Diagnostic Smoke Tests (`test-run`)

Executes internal sanity checks across all subsystems without binding network sockets:

```bash
./Monitor/run.sh test-run
```

---

## 4. REST API & WebSocket Specifications

When running `monitor serve`, the following HTTP endpoints are available:

| Endpoint | Method | Response | Description |
|---|:---:|---|---|
| `/` | `GET` | `text/html` | Embedded web dashboard SPA |
| `/api/v1/metrics` | `GET` | `application/json` | Current snapshot of CPU, RAM, Disk, and Process table |
| `/api/v1/host` | `GET` | `application/json` | Static hardware metadata (hostname, OS, cores, page size) |
| `/api/v1/alerts` | `GET` | `application/json` | Active alerts triggered by current resource usage |
| `/healthz` | `GET` | `application/json` | Health status probe (`{"status": "ok"}`) |

### WebSocket Endpoint (`ws://<host>:<ws-port>/ws`)

Clients connecting to the WebSocket port receive periodic JSON frames formatted as:
```json
{
  "timestamp_utc": "2026-10-17T06:00:00Z",
  "cpu": { "cores": 8, "usage_percent": 18.4 },
  "memory": { "total_bytes": 17179869184, "used_bytes": 8589934592, "usage_percent": 50.0 },
  "disks": [{ "mount_point": "/", "usage_percent": 58.2 }],
  "top_processes": [
    { "pid": 4321, "user": "alice", "cpu_percent": 8.5, "mem_percent": 2.1, "command": "koloq-compiler" }
  ],
  "active_alerts": []
}
```

---

## 5. Running Tests

To run the complete automated test suite for Monitor:

```bash
koloq test -p monitor
```

## 6. Packaging: Supervision and Memory

Monitor ships what the Koloq runtime needs with the package itself, so it behaves the
same under `koloq run`, `koloq test`, or `kqvm target/debug/monitor.kqx` started from any
directory:

- **`runtime/signalcoordinator.actor`** supervises the `monitor.SignalCoordinator`
  actor (Koloq guide, chapter 44): restarted after a crash (`policy = "on-failure"`,
  at most 3 times a minute), and an `await` on it gives up after 2 s. `koloq build` checks the
  file as the VM reads it and deploys it into `target/debug/runtime/monitor/`; a
  deployment replaces it with `KOLOQ_RUNTIME_DIR`.
- **`runtime/runtime.toml`** is Monitor's own runtime configuration: two workers for
  its actors' pool. `koloq build` deploys it beside the descriptor, in
  `target/debug/runtime/monitor/runtime.toml`, where the VM looks for
  `monitor.kqx` — the other samples of the workspace keep their own defaults. A
  deployment replaces it whole with `KOLOQ_RUNTIME_CONFIG`.
- **`heap-size = "64M"`** in `koloq.toml`: the heap the program needs, written into
  `monitor.kqx`. The VM keeps it as a minimum, so no `--heap-size` is needed; a
  deployment can give more (`KOLOQ_VM_HEAP_SIZE`), never less.
