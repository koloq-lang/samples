# Technical Specification — Monitor

**Monitor** is a real-time host system monitoring daemon, telemetry engine, and web dashboard built with **Koloq**. It demonstrates deep integration of standard network, asynchronous, system introspection, process execution, templating, and signal handling modules (`sys`, `process`, `net.http`, `net.websocket`, `template`, `signal`, `time`, `encoding.json`, `cli`, `term`).

---

## 1. Executive Summary & Goals

### 1.1 Context & Purpose
Modern servers and edge nodes require lightweight, low-overhead monitoring tools that can run without bulky runtimes. `Monitor` delivers:
- Fast host resource inspection with zero external dependencies.
- A concurrent embedded HTTP/1.1 API server distributing host status and web UI assets.
- A full-duplex WebSocket stream broadcasting live telemetry frames directly to browser clients.
- Dynamic threshold alerting with templated HTML email/report generation.
- An interactive terminal dashboard mode utilizing rich ANSI formatting.
- Robust POSIX signal handling for graceful shutdown.

### 1.2 Key Objectives
1. **Host Introspection via `sys`**: Accurately sample CPU topology, total/available memory, filesystem storage capacity, and host identity.
2. **Subprocess Management via `process`**: Extract process tables and system metrics via standard system utilities.
3. **Dual Network Delivery (`net.http` & `net.websocket`)**:
   - HTTP server for RESTful JSON endpoints and static dashboard assets.
   - WebSocket streaming for continuous, sub-second telemetry updates without page reloads.
4. **HTML Templating via `template`**: Compile and render alert notifications with conditional directives (`@{ if ... }`), loops (`@{ for ... }`), and HTML escaping.
5. **Clean POSIX Signals via `signal`**: Channel OS termination signals (`SIGINT`, `SIGTERM`) into an actor message loop for orderly shutdown.
6. **Dual Display**: Both a web browser interface and a colorful console dashboard (`term`).

---

## 2. System Architecture

```
                    ┌──────────────────────────────────────────┐
                    │                Monitor                 │
                    └──────────────────────────────────────────┘
                                         │
                 ┌───────────────────────┼───────────────────────┐
                 ▼                       ▼                       ▼
       ┌───────────────────┐   ┌───────────────────┐   ┌───────────────────┐
       │ System Collector  │   │ Process Inspector │   │   Alert Engine    │
       │   (`std/sys`)     │   │  (`std/process`)  │   │  (`std/template`) │
       └───────────────────┘   └───────────────────┘   └───────────────────┘
                 │                       │                       │
                 └───────────────────────┼───────────────────────┘
                                         │
                                         ▼
                            ┌────────────────────────┐
                            │ Telemetry Hub / State  │
                            └────────────────────────┘
                                         │
                 ┌───────────────────────┴───────────────────────┐
                 ▼                                               ▼
       ┌───────────────────┐                           ┌───────────────────┐
       │   HTTP REST API   │                           │ WebSocket Stream  │
       │  (`std/net.http`) │                           │(`std/net.websocket│
       └───────────────────┘                           └───────────────────┘
                 │                                               │
                 ▼                                               ▼
          REST Clients /                                   Web Dashboard /
         Static Web Assets                              Real-Time Telemetry
```

### 2.1 Core Subsystems

1. **System Collector (`sys_collector.kq`)**:
   - Queries hardware metrics via `sys`: CPU count, total/available RAM, filesystem storage (total, used, free).
   - Computes usage percentages, delta calculations, and uptime tracking.

2. **Process Inspector (`process_inspector.kq`)**:
   - Executes system process inspection through `process.Command` (e.g. `ps -ax -o pid,ppid,%cpu,%mem,comm`).
   - Parses tabular output into structured `ProcessInfo` objects, ranking top consumers by CPU and memory.

3. **Alert Engine (`alert_engine.kq`)**:
   - Evaluates configurable thresholds (e.g. CPU > 85%, RAM > 90%, Disk > 95%).
   - Compiles HTML alert templates via `template.compile(tpl_str, EscapeMode.HTML)`.
   - Formats structured event payloads into alert notifications.

4. **HTTP Server (`http_server.kq`)**:
   - Built on `net.http.Server`.
   - Routes:
     - `GET /` — Serves embedded single-page monitoring dashboard.
     - `GET /api/v1/health` — Service health and uptime.
     - `GET /api/v1/host` — Static machine details (hostname, CPUs, memory total).
     - `GET /api/v1/metrics` — Current telemetry snapshot in JSON.
     - `GET /api/v1/processes` — Top active processes.
     - `GET /api/v1/alerts` — Active alerts and recent triggers.

5. **WebSocket Telemetry Streamer (`ws_server.kq`)**:
   - Built on `net.websocket.WebSocketServer`.
   - Accepts browser WebSocket client connections (`ws://host:port/ws`).
   - Broadcasts serialized `TelemetrySnapshot` JSON frames at a periodic interval (e.g., 1000ms).

6. **Signal & Lifecycle Coordinator (`lifecycle.kq`)**:
   - Manages graceful shutdown through an actor listening for `os.signal.Signal.SIGINT` and `os.signal.Signal.SIGTERM`.
   - Ensures socket listeners, child streams, and background tasks terminate cleanly.

7. **CLI & Console UI (`cli_app.kq`, `terminal_ui.kq`)**:
   - Command-line parsing via `cli` (`serve`, `top`, `snapshot`, `alert-check`).
   - Rich terminal display with progress bars and ANSI colored metrics via `term`.

---

## 3. Data Models & JSON Schemas

### 3.1 Host Specification
```koloq
export class HostInfo {
    var hostname    : string
    var os_name     : string
    var cpu_cores   : int32
    var total_ram   : int64
    var user_name   : string
    var home_dir    : string
    var process_id  : int64
    var page_size   : int64
}
```

### 3.2 Real-Time Metrics
```koloq
export class CpuSnapshot {
    var cores         : int32
    var usage_percent : float64
}

export class MemorySnapshot {
    var total_bytes     : int64
    var available_bytes : int64
    var used_bytes      : int64
    var usage_percent   : float64
}

export class DiskSnapshot {
    var path          : string
    var total_bytes   : int64
    var used_bytes    : int64
    var free_bytes    : int64
    var usage_percent : float64
}

export class ProcessEntry {
    var pid         : int64
    var ppid        : int64
    var user        : string
    var cpu_percent : float64
    var mem_percent : float64
    var command     : string
}
```

### 3.3 Telemetry Snapshot (WebSocket & API Frame)
```koloq
export class TelemetryFrame {
    var timestamp_utc  : string
    var uptime_seconds : int64
    var cpu            : CpuSnapshot
    var memory         : MemorySnapshot
    var disks          : array<DiskSnapshot, 0>
    var top_processes  : array<ProcessEntry, 0>
    var active_alerts  : array<string, 0>
}
```

Example JSON Payload:
```json
{
  "timestamp": "2026-10-16T14:45:00Z",
  "uptime_seconds": 86400,
  "cpu": {
    "cores": 8,
    "usage_percent": 24.5
  },
  "memory": {
    "total_bytes": 17179869184,
    "available_bytes": 9448928000,
    "used_bytes": 7730941184,
    "usage_percent": 45.0
  },
  "disks": [
    {
      "path": "/",
      "total_bytes": 500107862016,
      "used_bytes": 245053852384,
      "free_bytes": 255054009632,
      "usage_percent": 49.0
    }
  ],
  "top_processes": [
    {
      "pid": 1042,
      "ppid": 1,
      "user": "alice",
      "cpu_percent": 12.4,
      "mem_percent": 3.8,
      "command": "koloq-server"
    }
  ],
  "active_alerts": []
}
```

---

## 4. Threshold & Alerting Engine

The alert engine continuously monitors incoming telemetry against configured rules:
- **CPU Threshold**: Alert when `cpu.usage_percent >= alert_cpu` (default 85%).
- **Memory Threshold**: Alert when `memory.usage_percent >= alert_mem` (default 90%).
- **Disk Threshold**: Alert when `disk.usage_percent >= alert_disk` (default 90%).

### 4.1 Alert Templating (`template` module)
When an alert fires, an HTML summary is generated using `std/template`:

```html
<div class="alert-card alert-@{ level }">
  <h3>Alert Triggered on @{ hostname }</h3>
  <p><strong>Metric:</strong> @{ metric_name }</p>
  <p><strong>Current Value:</strong> @{ current_val } (Threshold: @{ threshold_val })</p>
  <p><strong>Timestamp:</strong> @{ timestamp }</p>
  @{ if is_critical }
  <div class="badge-critical">ACTION REQUIRED IMMEDIATELY</div>
  @{ else }
  <div class="badge-warning">MONITORING WARNING</div>
  @{ end }
  <h4>Top Resource Consumers:</h4>
  <ul>
    @{ for proc in top_processes }
    <li>PID @{ proc.pid } - @{ proc.command } (@{ proc.usage }%)</li>
    @{ end }
  </ul>
</div>
```

---

## 5. Web Telemetry Dashboard

An embedded single-page application is served directly on `GET /`:
- **Header**: Hostname, OS platform, CPU model/cores, system uptime.
- **Resource Gauges**: Real-time dials/meters for CPU %, RAM %, and Filesystem %.
- **Process Table**: Sortable live listing of top processes by CPU and RAM.
- **WebSocket Connection Status**: Visual badge (Connected / Disconnected / Reconnecting).
- **Dark Aesthetic**: Clean, high-contrast visual design with smooth transitions.

---

## 6. Terminal Console Mode (`top`)

`vault top` or `monitor top` runs a terminal dashboard directly in the console:
- Uses `term` to clear screen and display live gauges:
```text
================================================================================
  Monitor — System Telemetry Dashboard           Host: dev-station [macOS]
================================================================================
  CPU Usage  [||||||||||||||||                    ]  38.2%  (8 Cores)
  RAM Usage  [||||||||||||||||||||||||            ]  62.1%  (10.2 / 16.0 GiB)
  Disk (/)   [||||||||||||                        ]  31.5%  (150 / 480 GiB)
--------------------------------------------------------------------------------
  Top Processes (Sorted by CPU%):
  PID     USER        CPU%    MEM%    COMMAND
  1420    alice       14.2     4.1    koloq-server
  8910    alice        8.5     2.3    build-worker
  302     root         1.2     0.8    syslogd
================================================================================
  [Q] Quit   [R] Refresh Rate   [H] Help                      Uptime: 2d 04h 12m
```

---

## 7. Command-Line Interface Surface

Built using `std/cli`:

```bash
# Start background HTTP and WebSocket telemetry server
monitor serve [--host 127.0.0.1] [--http-port 8080] [--ws-port 8081] [--interval 1000]

# Interactive live terminal dashboard
monitor top [--interval 1000]

# Generate a single JSON telemetry snapshot
monitor snapshot [--json] [--disk /]

# Run a self-test of collectors, templating, and server components
monitor test-run
```

---

## 8. Package Layout (`koloq`)

```text
Monitor/
├── koloq.toml               # Package manifest (kqx + kqs targets)
├── doc/
│   └── spec.md              # Technical specification (this document)
├── src/
│   ├── main.kq              # Entry point: `program main`, launches CLI
│   ├── cli_app.kq           # CLI argument parsing and dispatching
│   ├── model.kq             # Domain models (HostInfo, Snapshots, TelemetryFrame)
│   ├── sys_collector.kq     # System metric collection (`sys`, `time`)
│   ├── process_inspector.kq # Process listing & parsing (`process`)
│   ├── alert_engine.kq      # Alert evaluation and HTML templating (`template`)
│   ├── http_server.kq       # HTTP server & REST API (`net.http`)
│   ├── ws_server.kq         # WebSocket telemetry streamer (`net.websocket`)
│   ├── lifecycle.kq         # Graceful shutdown & POSIX signal coordinator (`signal`)
│   └── terminal_ui.kq       # ANSI terminal dashboard (`term`)
├── resources/
│   ├── dashboard.html       # Web dashboard HTML/JS frontend
│   └── alert_template.html  # HTML alert email/report template
└── tests/
    ├── collector_test.kq    # System metric sampling tests
    ├── process_test.kq      # Process inspector tests
    ├── template_test.kq     # Alert template compilation and rendering tests
    └── server_test.kq       # HTTP and WebSocket communication tests
```

---

## 9. Components

* **Domain Models & Host Introspection**
  - `model.kq` data structures.
  - `sys_collector.kq`, built on the `sys` functions.
  - `process_inspector.kq`, built on `process.Command`.
  - Tested by `collector_test.kq` and `process_test.kq`.

* **Alerting & HTML Templating**
  - `alert_engine.kq`, built on `std/template`.
  - Embedded threshold rules and conditional HTML generation.
  - Tested by `template_test.kq`.

* **Embedded HTTP REST Server**
  - `http_server.kq`, built on `std/net.http`.
  - REST API endpoints (`/api/v1/metrics`, `/api/v1/host`, `/api/v1/processes`, `/api/v1/health`).
  - Serves the web dashboard single-page application.

* **WebSocket Telemetry & Signal Coordination**
  - `ws_server.kq`, built on `std/net.websocket`.
  - Broadcasts live telemetry JSON frames periodically.
  - `lifecycle.kq` handles `std/signal` for graceful termination.

* **CLI, Terminal Dashboard & Workspace Integration**
  - `cli_app.kq` and `terminal_ui.kq`.
  - Unit and diagnostic tests across the test suites.
  - Built and tested with `koloq build -p monitor` and `koloq test -p monitor`.
