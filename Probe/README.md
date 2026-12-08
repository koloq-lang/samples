# Probe

**Probe** is a modern terminal HTTP/REST client, TLS certificate inspector, and API benchmarking utility written entirely in [Koloq](https://github.com/koloq-lang).

Inspired by the ergonomics of **HTTPie** and the performance measurement rigor of **wrk/k6**, Probe provides engineers with a unified command-line tool for exploring APIs, measuring latency percentiles, and verifying TLS certificates.

---

## Key Features

- **Ergonomic HTTP/REST Client (`req`):**
  - Intuitive request syntax supporting all standard HTTP verbs (`GET`, `POST`, `PUT`, `DELETE`, `PATCH`, `HEAD`).
  - Automatic JSON and XML syntax highlighting with syntax-aware ANSI colors.
  - Formatted status badges with color-coded response latency and payload size.
  - Filter modes: headers-only (`-I`), body-only (`-B`), or full machine-readable JSON (`-j`).

- **API Benchmarking Engine (`bench`):**
  - Multi-request performance testing with real-time throughput calculation (req/sec).
  - Statistical analysis powered by the standard `stats` module:
    - Min, Mean, Median ($p_{50}$), $p_{90}$, $p_{95}$, $p_{99}$, Max, and Standard Deviation.
  - Comprehensive status code breakdown and error accounting.

- **TLS & Certificate Inspector (`cert`):**
  - Direct TLS handshake inspection for any host and port.
  - Detailed X.509 metadata extraction: Subject Common Name, Issuer, Subject Alternative Names (SAN), Validity Window, SHA-256 fingerprint, negotiated cipher suite, and TLS version.
  - Automatic expiration alerts with color-coded days remaining badges.

- **Adaptive Terminal Aesthetics:**
  - Full terminal appearance detection (`term.is_light_background()`).
  - Automatically selects high-contrast palettes for light backgrounds (deep slate, dark blue, forest green) and vibrant hues for dark backgrounds (cyan, emerald, yellow).
  - Override via `--theme auto|light|dark`.

---

## Standard Modules Utilized

| Module | Purpose |
|---|---|
| `net.http` | HTTP/1.1 client request framing, connection pooling, and response parsing |
| `net.tls` | Encrypted TLS sockets, ALPN negotiation, and peer certificate extraction |
| `net.url` | RFC 3986 URL parsing and query normalization |
| `encoding.json` | JSON document parsing, structural tree traversal, and formatting |
| `stats` | Descriptive statistics (mean, median, quantiles, standard deviation) |
| `datetime` / `time` | High-resolution monotonic timers and ISO-8601 validity duration math |
| `term` | Terminal background detection, ANSI styling, and text attributes |
| `cli` | Structured command-line option and positional argument parsing |

---

## Installation & Building

Probe is part of the `samples` workspace and produces both a reusable module library (`target/debug/probe.kqs`) and a standalone executable (`target/debug/probe.kqx`).

```bash
# Build the package
koloq build -p probe

# Run all unit test suites
koloq test -p probe
```

---

## CLI Usage

### 1. HTTP Request (`req`)

```bash
# Basic GET request
./run.sh req https://api.github.com/zen

# POST request with custom header and JSON body
./run.sh req http://localhost:8080/api/items \
  -m POST \
  -H "Authorization: Bearer secret-token" \
  -d '{"name": "sensor-1", "value": 42}'

# Output raw JSON summary
./run.sh req https://httpbin.org/get -j

# Headers only
./run.sh req https://example.com -I
```

### 2. API Benchmarking (`bench`)

```bash
# Run 100 requests against an endpoint
./run.sh bench http://localhost:8080/api/health -n 100

# Benchmark a POST endpoint
./run.sh bench http://localhost:8080/api/echo -n 50 -m POST -d '{"ping": true}'
```

Example output:
```text
Probe Benchmark Summary
Target URL:   http://localhost:8080/api/health
Requests:     100  (Success: 100, Failed: 0)
Total Time:   48.20 ms
Throughput:   2074.68 req/sec

Status Codes:
  [200]: 100 (100.0%)

Latency Distribution:
  min:       0.32 ms
  mean:      0.46 ms
  p50 (med): 0.42 ms
  p90:       0.68 ms
  p95:       0.81 ms
  p99:       1.15 ms
  max:       1.42 ms
  stddev:    0.18 ms
```

### 3. TLS Certificate Inspection (`cert`)

```bash
# Inspect certificate for a public host
./run.sh cert github.com

# Inspect custom TLS port with self-signed certificate support
./run.sh cert 192.168.1.50 -p 8443 -k
```

### 4. Component Diagnostics (`test-run`)

```bash
./run.sh test-run
```

---

## Testing

Probe comes with 5 comprehensive unit test suites in `tests/`:

- `tests/request_test.kq`: Model serialization, HTTP method parsing, and URL normalization.
- `tests/highlight_test.kq`: MIME-type heuristics, JSON lexical coloring, and XML tag styler.
- `tests/tls_test.kq`: Host/port extraction, certificate validity, and expiration calculation.
- `tests/stats_test.kq`: Statistical percentile computations and benchmark view formatting.
- `tests/cli_test.kq`: CLI parser tree and theme resolution checks.

Execute all suites with:
```bash
koloq test -p probe
```
