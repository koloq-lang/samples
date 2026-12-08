# Technical Specification — Probe

**Probe** is a modern HTTP/REST client, TLS certificate inspector, and API benchmarking utility built with **Koloq**. Inspired by utilities such as HTTPie and curl with built-in benchmarking (wrk/k6), `Probe` demonstrates deep integration of standard networking, cryptography, serialization, statistics, and terminal formatting modules (`net.http`, `net.tls`, `net.url`, `encoding.json`, `encoding.yaml`, `encoding.xml`, `stats`, `term`, `time`, `cli`).

---

## 1. Executive Summary & Goals

### 1.1 Context & Purpose
Modern web and API developers need lightweight, terminal-native tools to quickly dispatch HTTP requests, debug payloads, inspect TLS certificates, and measure endpoint latency without installing heavyweight node/python environments. `Probe` provides:
- **Intuitive HTTP execution**: full support for HTTP/1.1 methods (`GET`, `POST`, `PUT`, `DELETE`, `PATCH`, `HEAD`, `OPTIONS`), custom headers, query parameters, basic auth, and bearer tokens.
- **Payload auto-formatting & syntax highlighting**: content-type detection with formatted and colorized output for JSON, YAML, XML, and HTML.
- **Deep TLS inspection**: validation of X.509 server certificates, cipher suites, protocol versions (TLS 1.2/1.3), custom CA roots, and mTLS client certificates.
- **Statistical API benchmarking**: high-accuracy latency sampling and distribution analysis using `std/stats` (mean, median, p90, p95, p99, standard deviation, and request throughput).
- **Clean ANSI tabular displays**: high-contrast formatting supporting both light and dark terminals (`term.is_light_background()`).

### 1.2 Key Objectives
1. **Network Client via `net.http` & `net.url`**: Construct robust HTTP requests with URL normalization, header manipulation, redirect handling, and configurable timeouts.
2. **Security & Cryptography via `net.tls`**: Verify certificates, extract subject/issuer identities and validity dates, support mutual TLS authentication (client cert + private key), and handle insecure/self-signed endpoints.
3. **Multi-Format Serialization (`encoding.*`)**: Parse, pretty-print, and colorize structured response payloads using `encoding.json`, `encoding.yaml`, and `encoding.xml`.
4. **Descriptive Statistics via `stats`**: Compute statistical metrics on request latency arrays (`mean`, `median`, `stddev`, `quantile`).
5. **Terminal UX & High Contrast via `term`**: Colored HTTP status badges (`200 OK` in green, `3xx` in cyan/blue, `4xx` in yellow/amber, `5xx` in red), header tables, and latency summaries adapted to dark and light terminal backgrounds.
6. **Extensible CLI via `cli`**: Provide subcommands (`req`, `bench`, `cert`, `test-run`) with comprehensive options.

---

## 2. System Architecture

```
                    ┌──────────────────────────────────────────┐
                    │                 Probe                  │
                    │               (`cli_app`)                │
                    └──────────────────────────────────────────┘
                                         │
                 ┌───────────────────────┼───────────────────────┐
                 ▼                       ▼                       ▼
        ┌───────────────────┐   ┌───────────────────┐   ┌───────────────────┐
        │   Request Engine  │   │   TLS Inspector   │   │ Benchmark Engine  │
        │   (`std/net.http`)│   │  (`std/net.tls`)  │   │   (`std/stats`)   │
        └───────────────────┘   └───────────────────┘   └───────────────────┘
                 │                       │                       │
                 └───────────────────────┼───────────────────────┘
                                         │
                                         ▼
                            ┌────────────────────────┐
                            │ Payload & Format Layer │
                            │ (`encoding.*`, `term`) │
                            └────────────────────────┘
                                         │
                 ┌───────────────────────┴───────────────────────┐
                 ▼                                               ▼
        ┌───────────────────┐                           ┌───────────────────┐
        │  Syntax Colorizer │                           │  Tabular Output   │
        │ (JSON, YAML, XML) │                           │ (Headers, Badges) │
        └───────────────────┘                           └───────────────────┘
```

### 2.1 Core Subsystems

1. **Request Engine (`request_engine.kq`)**:
   - Manages HTTP client lifecycle using `net.http.Client`.
   - Normalizes target URLs via `net.url.Url`.
   - Configures headers, query strings, request bodies, authentication (`Basic` and `Bearer`), and redirect policies.
   - Measures fine-grained request execution duration via `time.Instant`.

2. **TLS Inspector (`tls_inspector.kq`)**:
   - Manages `net.tls.TlsContext` configuration (custom CA files, client certificates for mTLS, SNI, ALPN).
   - Inspects remote peer certificate metadata: subject Common Name (CN), issuer organization, serial number, validity date range (`not_before`, `not_after`), expiration alerts, and cipher suite.
   - Supports `--insecure` (`-k`) mode for development certificates.

3. **Payload Highlighter (`highlighter.kq`)**:
   - Detects MIME types from `Content-Type` headers (`application/json`, `application/yaml`, `text/xml`, `text/html`).
   - Parses and re-serializes with indentation:
     - JSON via `encoding.json.JsonValue`.
     - YAML via `encoding.yaml.YamlValue`.
     - XML tag formatting via `encoding.xml`.
   - Applies lexical syntax highlighting using `term` colors (keys, strings, numbers, booleans, nulls) with adaptive dark/light palettes.

4. **Benchmark Engine (`benchmark_engine.kq`)**:
   - Runs sequential or multi-sample requests against target endpoints.
   - Records individual sample durations in microseconds/milliseconds.
   - Calculates statistical metrics using `std/stats`:
     - Sample size ($N$), successful ($2xx/3xx$), client errors ($4xx$), server errors ($5xx$).
     - Min, Max, Mean, Median ($p_{50}$), $p_{90}$, $p_{95}$, $p_{99}$, and standard deviation ($\sigma$).
     - Effective throughput in requests per second (RPS) and data transfer rate.

5. **Terminal Output Formatter (`formatter.kq`)**:
   - Formats HTTP status lines with colored badges.
   - Displays header tables using ANSI box characters (`╭───╮`).
   - Renders visual benchmark summaries with percentile ladders and text-based latency distribution bars.
   - Automatically adapts colors to dark and light terminal backgrounds via `term.is_light_background()`.

6. **CLI Application (`cli_app.kq`, `main.kq`)**:
   - Configures CLI commands, flags, and options via `std/cli`.

---

## 3. Command-Line Interface Specification

`Probe` exposes subcommands designed for clarity and rapid terminal usage:

```
probe [subcommand] [options] <url>

Subcommands:
  req, request      Execute an HTTP request and display styled response
  bench, benchmark  Benchmark an HTTP endpoint with statistical distribution
  cert, tls         Inspect remote TLS configuration and X.509 certificate
  test-run          Execute internal diagnostic self-tests
```

### 3.1 `req` (or `request`) Command

Executes a single HTTP request, displaying colored status badge, headers, and pretty-printed body.

```bash
probe req [METHOD] <URL> [OPTIONS]
```

**Options:**
- `-m, --method <METHOD>`: HTTP method (`GET`, `POST`, `PUT`, `DELETE`, `PATCH`, `HEAD`, `OPTIONS`). Default: `GET`.
- `-H, --header <NAME:VALUE>`: Add custom HTTP request header (repeatable).
- `-d, --data <DATA>`: Request body string (JSON, text, form).
- `-a, --auth <USER:PASS>`: HTTP Basic authentication credentials.
- `-b, --bearer <TOKEN>`: Bearer authentication token.
- `-t, --timeout <MS>`: Request timeout in milliseconds (default: `10000`).
- `-L, --location`: Follow HTTP `3xx` redirects (default: `true`, up to 5 hops).
- `-k, --insecure`: Allow self-signed or invalid TLS certificates.
- `--ca-cert <PATH>`: Custom CA root certificate file.
- `--cert <PATH>`: Client certificate for mTLS.
- `--key <PATH>`: Client private key for mTLS.
- `-v, --verbose`: Print request headers and body alongside response.
- `--raw`: Disable pretty-printing and syntax highlighting.
- `--theme <auto|light|dark>`: Terminal color theme (default: `auto`).

### 3.2 `bench` (or `benchmark`) Command

Runs repeated HTTP requests against an endpoint and outputs comprehensive latency statistics.

```bash
probe bench <URL> [OPTIONS]
```

**Options:**
- `-c, --count <N>`: Total number of requests to execute (default: `50`).
- `-w, --warmup <N>`: Warmup requests not included in statistics (default: `3`).
- `-m, --method <METHOD>`: HTTP method (default: `GET`).
- `-H, --header <NAME:VALUE>`: Custom header.
- `-d, --data <DATA>`: Request body string.
- `-t, --timeout <MS>`: Individual request timeout in milliseconds (default: `5000`).
- `-k, --insecure`: Allow insecure TLS.
- `--theme <auto|light|dark>`: Terminal color theme.

### 3.3 `cert` (or `tls`) Command

Connects to an HTTPS endpoint, inspects the TLS handshake, and displays the X.509 certificate chain.

```bash
probe cert <URL> [OPTIONS]
```

**Options:**
- `--ca-cert <PATH>`: Custom CA bundle.
- `-k, --insecure`: Display certificate details even if validation fails.
- `--theme <auto|light|dark>`: Terminal color theme.

---

## 4. Domain Data Model & Types

### 4.1 Request & Response Models (`model.kq`)

```koloq
module probe

import net.http
import net.url
import time

export class RequestConfig {
    var method : string
    var url : string
    var headers : array<string, 0>
    var body : string
    var timeout_ms : int32
    var follow_redirects : bool
    var max_redirects : int32
    var insecure : bool
    var ca_cert_path : string
    var client_cert_path : string
    var client_key_path : string
    var verbose : bool
    var raw : bool
    var theme_mode : string

    fn init(url : string) var { ... }
}

export class ResponseSummary {
    var status_code : int32
    var status_text : string
    var header_names : array<string, 0>
    var header_values : array<string, 0>
    var body : string
    var elapsed_ms : float64
    var content_type : string
    var content_length : int64

    fn init(code : int32, text : string) var { ... }
    fn get_header(name : string) -> string { ... }
}
```

### 4.2 TLS Certificate Model (`model.kq`)

```koloq
export class TlsCertSummary {
    var host : string
    var port : int32
    var tls_version : string
    var cipher_suite : string
    var subject : string
    var issuer : string
    var valid_from : string
    var valid_until : string
    var days_remaining : int32
    var is_expired : bool
    var is_verified : bool
    var verification_error : string

    fn init(host : string, port : int32) var { ... }
}
```

### 4.3 Benchmark Statistics Model (`model.kq`)

```koloq
export class BenchmarkResult {
    var target_url : string
    var total_requests : int32
    var success_count : int32
    var error_count : int32
    var total_duration_ms : float64
    var requests_per_sec : float64
    var latencies_ms : array<float64, 0>

    // Metrics computed via std/stats
    var min_ms : float64
    var max_ms : float64
    var mean_ms : float64
    var median_ms : float64
    var stddev_ms : float64
    var p90_ms : float64
    var p95_ms : float64
    var p99_ms : float64

    fn init(url : string) var { ... }
    fn compute_statistics() var { ... }
}
```

---

## 5. Components

### Core Models & Request Engine
- Package scaffolding: `koloq.toml`, `run.sh`, `src/model.kq`.
- Implementation of `RequestEngine` wrapping `net.http.Client` with header normalization, HTTP methods, timeout handling, and latency measurement.
- Unit tests validating request configuration, URL parsing, and response summary.

### Payload Highlighter & Formatter
- Implementation of `highlighter.kq`: MIME-type detection, JSON formatting via `encoding.json`, YAML formatting via `encoding.yaml`, and XML formatting.
- Syntax colorization with adaptive light/dark theme support.
- Implementation of `formatter.kq`: status badges (`[200 OK]`), header tables, and response output.
- Unit tests verifying syntax highlighting and formatters.

### TLS & Certificate Inspector
- Implementation of `tls_inspector.kq`: `net.tls.TlsContext` setup, certificate validation, X.509 field extraction (subject, issuer, dates, cipher).
- Certificate summary formatting with expiry countdown badges.
- Unit tests with mock certificate data and live TLS connection validation.

### Benchmark Engine & Statistics
- Implementation of `benchmark_engine.kq`: execution loop, duration tracking, error counting.
- Statistical calculations leveraging `std/stats` (`stats.mean`, `stats.median`, `stats.stddev`, `stats.quantile`).
- Percentile ladder and latency distribution rendering in `formatter.kq`.
- Unit tests validating statistical calculations on known distributions.

### CLI Application, Dual Target Packaging & Self-Diagnostics
- Implementation of `cli_app.kq`: `req`, `bench`, `cert`, `test-run` subcommands.
- Dual target layout (`kqs` module library + `kqx` executable).
- Comprehensive test suite covering all modules.
- End-to-end verification with both remote and local test endpoints.

---

## 6. Testing Strategy

1. **Unit Tests**:
   - `request_test.kq`: HTTP request building, header parsing, status resolution.
   - `highlight_test.kq`: JSON/YAML/XML formatting and token colorization.
   - `stats_test.kq`: Verification of mean, median, percentiles (p90, p95, p99) against known mathematical datasets.
   - `tls_test.kq`: Certificate summary parsing, expiry calculation, and TLS context configuration.
2. **Integration Tests**:
   - `cli_test.kq`: CLI parser verification, argument handling, and diagnostic self-test (`test-run`).
3. **Execution Verification**:
   - All suites executed via `koloq test -p probe`.
   - Native verification via `./Probe/run.sh req` and `./Probe/run.sh bench`.
