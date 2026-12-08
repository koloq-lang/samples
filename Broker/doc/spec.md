# Technical Specification — Broker

**Broker** is a high-performance, asynchronous, lock-free distributed message broker and Publish/Subscribe / FIFO Queue server built with **Koloq**.

It demonstrates deep integration of standard concurrency, network, binary serialization, cryptography/hashing, logging, and terminal formatting modules (`vm.actor`, `net`, `net.socket`, `encoding.binary`, `hash`, `log`, `signal`, `time`, `datetime`, `cli`, `term`).

---

## 1. Executive Summary & Goals

### 1.1 Context & Purpose
Modern distributed architectures and microservices require lightweight, resilient, and high-throughput messaging middleware without heavy JVM or Erlang runtime footprints. `Broker` delivers:
- **Lock-free Actor Concurrency**: Every topic partition, FIFO queue, and connected client session runs as an independent, isolated Koloq actor (`class ... extends Actor`).
- **Declarative Actor Supervision (Koloq Chapter 44)**: Automatic failure recovery via `.actor` descriptors in `runtime/` (`policy = "on-failure"`, backoff strategies, restart quotas, and call timeouts).
- **Sized Worker Pools & Packaging**: Declarative actor thread pool sizing via `runtime/runtime.toml` and heap declaration (`heap-size = "64M"` in `koloq.toml`).
- **Compact Framed Binary Wire Protocol ("Frame")**: Big-endian binary protocol featuring magic bytes (`NXBK`), packet types, sequence IDs, payload length bounds, and CRC32 payload verification via `std/hash`.
- **Flexible Topic Routing**: Hierarchical topic trees supporting both single-level wildcards (`+` / `*`) and multi-level wildcards (`#`).
- **FIFO Queues with Competing Consumers**: Round-robin task dispatch with acknowledgment (`ACK`), timeout detection, and dead-letter handling.
- **Full Operational CLI**: Standalone server daemon, producer/consumer client utilities, throughput benchmark suite, and terminal monitoring console (`top`).

### 1.2 Key Objectives
1. **Actor Supervision & Fault Tolerance (`vm.actor` & Chapter 44)**: Implement the "let it crash" philosophy where failing client sessions or worker actors are automatically restarted or cleaned up by declarative supervision descriptors.
2. **Binary Frame Protocol (`encoding.binary` & `hash`)**: Serialize and parse framed binary packets with Big-Endian endianness and hardware-accelerated CRC32 checksums.
3. **High-Performance TCP Networking (`net` & `net.socket`)**: Support concurrent incoming client connections multiplexed through dedicated actor sessions.
4. **Hierarchical Topic Matching**: Route messages efficiently to thousands of active subscriber actors using prefix-tree (Trie) topic resolution.
5. **FIFO Queue Dispatch**: Support point-to-point queues where messages are consumed round-robin by connected worker actors.
6. **Integrated CLI & Diagnostics (`cli`, `term`, `log`)**: Provide CLI subcommands (`server`, `pub`, `sub`, `bench`, `top`, `test-run`) with structured leveled logging and live ANSI metric gauges.

---

## 2. System Architecture & Actor Topology

```
                         ┌──────────────────────────────────────────┐
                         │              Broker CLI                │
                         │              (`cli_app`)                 │
                         └──────────────────────────────────────────┘
                                              │
                     ┌────────────────────────┼────────────────────────┐
                     ▼                        ▼                        ▼
           ┌───────────────────┐    ┌───────────────────┐    ┌───────────────────┐
           │   Broker Server   │    │  Producer Client  │    │ Consumer Client   │
           │ (`TcpListener`)   │    │   (`TcpStream`)   │    │   (`TcpStream`)   │
           └───────────────────┘    └───────────────────┘    └───────────────────┘
                     │
         [spawn session per client]
                     ▼
           ┌───────────────────┐
           │ClientSessionActor │ ◄── Supervised (runtime/clientsession.actor)
           │ (`net.TcpStream`) │
           └───────────────────┘
                     │ (asynchronous message passing async / await)
                     ▼
       ┌───────────────────────────┐
       │     BrokerCoordinator     │ ◄── Supervised (runtime/brokercoordinator.actor)
       │ (Routing Table, Topology) │
       └───────────────────────────┘
         │                       │
         ▼                       ▼
┌──────────────────┐    ┌──────────────────┐
│TopicPartitionActor│   │   QueueWorker    │ ◄── Supervised (runtime/*.actor)
│ (Pub/Sub Engine) │    │  (FIFO Queues)   │
└──────────────────┘    └──────────────────┘
         │                       │
         └───────────┬───────────┘
                     ▼
           ┌───────────────────┐
           │BrokerMetricsActor │ ◄── Throughput & Statistics Engine
           └───────────────────┘
```

### 2.1 Core Actor Subsystems

1. **`BrokerCoordinator` (`broker_coordinator.kq`)**:
   - Central routing coordinator and topic registry.
   - Maintains the topic prefix tree, active subscriptions, and FIFO queue registries.
   - Receives routing requests from `ClientSessionActor` instances via request-reply (`await`) or fire-and-forget (a plain call).
   - Supervised in `runtime/brokercoordinator.actor` (`policy = "on-failure"`, `max_restarts = 5`, `within = "1min"`, `call_wait_timeout = "3s"`).

2. **`TopicPartitionActor` (`topic_partition.kq`)**:
   - Manages state, message sequence numbers, and fan-out dispatch for an active topic or partition.
   - Holds subscriber lists and distributes messages concurrently without blocking the sender.
   - Supervised in `runtime/topicpartition.actor` (`policy = "on-failure"`, `max_restarts = 10`).

3. **`QueueWorker` (`queue_worker.kq`)**:
   - Handles point-to-point queues (`queue://<name>`) with competing consumers.
   - Buffers messages in FIFO order and dispatches them round-robin to idle subscribers.
   - Tracks inflight deliveries, awaits `ACK` packets, and re-enqueues on timeout.

4. **`ClientSessionActor` (`client_session.kq`)**:
   - Spawned for each incoming TCP connection accepted by `TcpListener`.
   - Reads incoming binary frames from the socket, validates CRC32, decodes commands, and interfaces with the `BrokerCoordinator`.
   - Automatically unregisters all client subscriptions on socket disconnection or client crash (`onStop` / `onError`).

5. **`BrokerMetricsActor` (`metrics.kq`)**:
   - Aggregates real-time performance indicators: incoming/outgoing messages per second, active connections, total topics, and memory queue depths.
   - Provides thread-safe telemetry snapshots for CLI monitoring (`top`) and benchmark runs.

6. **`SignalCoordinator` (`signal_coordinator.kq`)**:
   - Captures POSIX signals (`SIGINT`, `SIGTERM`) asynchronously to perform clean socket shutdown and flush inflight messages.

---

## 3. Framed Binary Wire Protocol ("Frame")

Broker uses a compact, low-overhead binary framing protocol designed for rapid serialization and parsing via `std/encoding.binary` and `std/hash`.

### 3.1 Packet Header Layout (22 Bytes Fixed Header)

```
 0                   1                   2                   3
 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1
+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+
|       Magic 'N' 'X' 'B' 'K' (0x4E 0x58 0x42 0x4B)             |
+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+
|  Version (1)  |  Packet Type  |             Flags             |
+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+
|                                                               |
+                       Sequence ID (uint64)                    +
|                                                               |
+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+
|        Topic Length (uint16)  |      Payload Length (uint32)  |
+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+
|   Payload Length (cont.)      |        CRC32 Checksum         |
+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+
|     CRC32 Checksum (cont.)    |   Topic String (UTF-8) ...    |
+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+
|                        Payload Bytes ...                      |
+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+
```

### 3.2 Packet Types

| Type Code | Name | Direction | Description |
|---|---|:---:|---|
| `0x01` | `CONNECT` | Client ➔ Server | Initial handshake with Client ID and credentials |
| `0x02` | `CONNACK` | Server ➔ Client | Connection acknowledged with Assigned Session ID and status |
| `0x03` | `PUBLISH` | Client ➔ Server | Publish a message to a specific topic |
| `0x04` | `PUBACK` | Server ➔ Client | Acknowledge publication receipt |
| `0x05` | `SUBSCRIBE` | Client ➔ Server | Subscribe to a topic filter (with wildcard support) |
| `0x06` | `SUBACK` | Server ➔ Client | Acknowledge subscription request |
| `0x07` | `UNSUBSCRIBE` | Client ➔ Server | Remove an active subscription |
| `0x08` | `MESSAGE` | Server ➔ Client | Broker pushes a published message to a subscriber |
| `0x09` | `ACK` | Client ➔ Server | Consumer acknowledges processing a queue message |
| `0x0A` | `POLL` | Client ➔ Server | Pull-based request for the next message in a FIFO queue |
| `0x0B` | `PING` | Bidirectional | Heartbeat keepalive ping |
| `0x0C` | `PONG` | Bidirectional | Heartbeat keepalive pong |
| `0x0F` | `DISCONNECT` | Bidirectional | Graceful connection termination |

### 3.3 Integrity Check (`hash.crc32`)
The 4-byte CRC32 field validates the integrity of the variable-length payload. When receiving a frame, the receiver computes `hash.crc32(payload_bytes)`:
- If checksum matches: frame is processed.
- If checksum fails: frame is rejected, error counter incremented, and an error response is emitted.

---

## 4. Topic Routing & Wildcard Specifications

### 4.1 Topic Format
Topics are structured hierarchical strings using `/` as the delimiter (e.g., `sensors/temp/room1`, `orders/eu/checkout`).

### 4.2 Wildcard Tokens
1. **Single-Level Wildcard (`+` or `*`)**:
   - Matches exactly one segment of the topic hierarchy.
   - Example: `sensors/+/temp` matches `sensors/bedroom/temp` and `sensors/kitchen/temp`, but NOT `sensors/temp` or `sensors/us/west/temp`.
2. **Multi-Level Wildcard (`#`)**:
   - Matches zero or more segments at the end of the topic hierarchy.
   - Must appear as the final segment of a topic pattern.
   - Example: `orders/#` matches `orders`, `orders/eu`, `orders/eu/checkout`, and `orders/asia/retail/confirmed`.

### 4.3 FIFO Queues
Topics starting with the prefix `queue://` (e.g., `queue://tasks`, `queue://emails`) trigger point-to-point work queue semantics:
- Messages published to `queue://tasks` are queued in FIFO order.
- Messages are delivered to **one consumer only** using round-robin distribution among active consumers.

---

## 5. Command-Line Interface Specification

```
broker <subcommand> [options]

Subcommands:
  server       Start the high-throughput TCP broker daemon
  pub          Publish a message to a topic
  sub          Subscribe to a topic and listen for incoming messages
  bench        Execute multi-actor concurrent publish/subscribe benchmark
  top          Run live interactive terminal monitoring dashboard
  test-run     Execute internal diagnostics and component self-tests
```

### 5.1 `server` Command
Starts the TCP message broker daemon:
```bash
broker server [OPTIONS]
```
**Options:**
- `-H, --host <HOST>`: Bind interface address (default: `127.0.0.1`).
- `-p, --port <PORT>`: TCP listening port (default: `7070`).
- `-w, --workers <N>`: Worker thread pool size (default: `4`).
- `--log-level <LEVEL>`: Logging level (`debug`, `info`, `warn`, `error`, default: `info`).
- `--log-file <PATH>`: Optional file destination for structured logs.

### 5.2 `pub` Command
Publishes a message to a remote broker:
```bash
broker pub -t <TOPIC> -m <MESSAGE> [OPTIONS]
```
**Options:**
- `-H, --host <HOST>`: Broker host (default: `127.0.0.1`).
- `-p, --port <PORT>`: Broker port (default: `7070`).
- `-t, --topic <TOPIC>`: Destination topic (required).
- `-m, --message <MSG>`: Message payload string (required).
- `-q, --qos <QOS>`: Quality of Service (0: fire-and-forget, 1: wait for PUBACK, default: `1`).

### 5.3 `sub` Command
Subscribes to a topic pattern and streams received messages to stdout:
```bash
broker sub -t <TOPIC> [OPTIONS]
```
**Options:**
- `-H, --host <HOST>`: Broker host (default: `127.0.0.1`).
- `-p, --port <PORT>`: Broker port (default: `7070`).
- `-t, --topic <TOPIC>`: Subscription topic pattern (e.g., `sensors/#`, required).
- `-v, --verbose`: Print packet metadata (sequence ID, timestamp, CRC32, topic).
- `-c, --count <N>`: Exit after receiving N messages (default: `-1` for continuous).

### 5.4 `bench` Command
Executes an in-memory or networked multi-actor benchmark measuring throughput and latency:
```bash
broker bench [OPTIONS]
```
**Options:**
- `-c, --count <N>`: Total messages to publish (default: `10000`).
- `-p, --producers <N>`: Concurrent producer actor count (default: `4`).
- `-s, --subscribers <N>`: Concurrent subscriber actor count (default: `4`).
- `-t, --topic <TOPIC>`: Benchmark target topic (default: `bench/test`).

### 5.5 `top` Command
Displays an interactive ANSI console dashboard tracking broker performance:
```bash
broker top [OPTIONS]
```
**Options:**
- `-H, --host <HOST>`: Broker host (default: `127.0.0.1`).
- `-p, --port <PORT>`: Broker port (default: `7070`).
- `-i, --interval <MS>`: Refresh interval in milliseconds (default: `1000`).
- `--theme <auto|light|dark>`: Terminal color theme.

---

## 6. Components

### Binary Frame Protocol & CRC32 Codec
- Binary models: `Frame`, `PacketType`, header packing and unpacking via `encoding.binary.BinaryWriter` and `BinaryReader`.
- Checksum validation using `hash.crc32`.
- Unit tests: frame serialization round-trips, truncated buffer detection, CRC mismatch handling.

### Topic Prefix Tree, Wildcard Matching & FIFO Queue Buffers
- Implementation of `TopicTree`: hierarchical node tree supporting segment insertion, removal, and wildcard queries (`+` and `#`).
- Implementation of `MessageQueue`: bounded FIFO memory buffer with sequence numbering, acknowledgment tracking, and dead-letter detection.
- Unit tests: single-level wildcard matching, multi-level wildcard trailing resolution, queue ordering and peek/pop semantics.

### Actor Topology, Supervision & Packaging
- Definition of actors:
  - `BrokerCoordinator` managing topics and routing tables.
  - `TopicPartitionActor` managing per-partition publish fan-out.
  - `QueueWorker` managing competing consumer queues.
  - `SignalCoordinator` handling OS termination signals.
- Configuration of declarative supervision descriptors in `runtime/`:
  - `runtime/brokercoordinator.actor` (`policy = "on-failure"`, `max_restarts = 5`).
  - `runtime/topicpartition.actor` (`policy = "on-failure"`).
  - `runtime/queueworker.actor` (`policy = "on-failure"`).
  - `runtime/runtime.toml` configuring worker thread pool (`[runtime.pools.actors] threads = 4`).
- Package manifest `koloq.toml` declaring `heap-size = "64M"` and dual targets (`kqs` + `kqx`).

### Network Server, Client Sessions & Connection Protocol
- TCP Server implementation using `net.TcpListener` accepting client sockets.
- `ClientSessionActor` handling socket read/write loops, message framing, heartbeat pings/pongs, and connection teardown.
- High-level client API (`BrokerClient`) providing simple `connect`, `publish`, `subscribe`, and `poll` methods.
- Integration tests: live TCP client-server connections, publish-subscribe message flow, and disconnect handling.

### CLI Application, Benchmarking, TUI Monitor & Self-Diagnostics
- Full CLI application in `cli_app.kq`: `server`, `pub`, `sub`, `bench`, `top`, `test-run`.
- High-performance benchmark engine computing msg/sec and latency distributions.
- Console monitoring dashboard with high-contrast theme adaptation (`term.is_light_background()`).
- Shell launcher `run.sh` and end-to-end documentation in `Broker/README.md`.

---

## 7. Testing Strategy

1. **Unit Tests**:
   - `protocol_test.kq`: Binary frame encoding/decoding, CRC32 verification, bad header rejection.
   - `routing_test.kq`: Exact topic matching, single wildcard (`+`), multi wildcard (`#`), non-matching edge cases.
   - `queue_test.kq`: FIFO ordering, round-robin dispatch, ACK handling, and timeout requeue.
2. **Actor & Supervision Tests**:
   - `actor_test.kq`: Actor lifecycle (`onStart`, `onStop`), supervised restart on unhandled failure, actor message passing (`async` and `await`).
3. **Integration Tests**:
   - `network_test.kq`: End-to-end TCP client connection, publish, wildcard subscribe, and frame reception.
4. **Execution Verification**:
   - Automated test suite execution: `koloq test -p broker`.
   - Standalone execution: `./Broker/run.sh test-run`.
