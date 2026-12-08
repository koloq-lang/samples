# Broker 🎭

**Broker** is a distributed lock-free message broker and Actor Pub/Sub / FIFO Queue server built entirely in the [Koloq](https://github.com/koloq-lang) programming language.

It showcases the Koloq Actor model (`vm.actor`), message passing (`async`, `await`), declarative supervision (Chapter 44: `runtime/*.actor`, `runtime/runtime.toml`), framed binary networking, and CRC32 payload verification.

---

## 🌟 Key Features

- **Actor-Driven Concurrency**: Every client session and partition is an actor supervised under one-for-one policies with automatic fault recovery.
- **Compact Framed Binary Protocol (Frame)**: Fixed 26-byte header with magic bytes (`NXBK`), Big-Endian integers, packet types, sequence IDs, and CRC32 payload checksum verification.
- **Topic Routing & Wildcards**: Full support for hierarchical topics with single-level (`+` or `*`) and multi-level trailing (`#`) wildcards.
- **Point-to-Point FIFO Queues**: Dedicated `queue://<name>` semantics with competing consumer round-robin dispatch, ACK tracking, and timeout requeue.
- **Operational CLI**: Built-in subcommands for `server`, `pub`, `sub`, `bench`, `top`, and `test-run`.

---

## 🚀 Quick Start

### 1. Launch the Broker Server
```bash
# Start server on default port 9092
./Broker/run.sh server

# Or bind to custom host and port
./Broker/run.sh server --host 127.0.0.1 --port 9092
```

### 2. Subscribe to Topics
```bash
# Subscribe to all sensor events
./Broker/run.sh sub --topic "sensors/#" --count 5
```

### 3. Publish Messages
```bash
# Publish with QoS 1 (waits for PUBACK)
./Broker/run.sh pub --topic "sensors/living/temp" --message "21.5C" --qos 1
```

### 4. Competing Consumer FIFO Queues
```bash
# Publish work items to a queue
./Broker/run.sh pub --topic "queue://tasks" --message "task-payload-001"

# Consume work items from the queue
./Broker/run.sh sub --topic "queue://tasks" --count 1
```

### 5. Inspect Broker Status
```bash
./Broker/run.sh top
```

### 6. Run In-Memory Actor & Codec Benchmarks
```bash
./Broker/run.sh bench --count 5000
```

### 7. Run Component Diagnostic Self-Test
```bash
./Broker/run.sh test-run
```

---

## 📦 Architecture

```
                       +-----------------------------+
                       |      BrokerServer (TCP)     |
                       |       tcp://0.0.0.0:9092    |
                       +--------------+--------------+
                                      | accepts
                                      v
                       +-----------------------------+
                       |     ClientSessionActor      |
                       |  (Frame Decoder & Codec)  |
                       +--------------+--------------+
                                      |
                     +----------------+----------------+
                     |                |                |
                     v                v                v
         +-----------------------+ +-----------------------+
         |   TopicRouter         | |   MessageQueue        |
         | (sensors/+/temp, #)   | | (queue://orders)      |
         +-----------------------+ +-----------------------+
                     ^
                     | supervised by
         +-----------------------+
         |   BrokerCoordinator   | (Actor Pool: 4 threads)
         | runtime/*.actor     |
         +-----------------------+
```

---

## 🧪 Testing

Execute test suites using `koloq`:
```bash
koloq test -p broker
```

All 5 test suites (19 test cases) cover protocol framing, CRC32 verification, topic matching wildcards, FIFO queue competing consumers, actor supervision, and full-stack TCP client-server communication.
