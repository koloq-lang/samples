#!/bin/bash
# Copyright (c) 2026 Koloq contributors
# SPDX-License-Identifier: MIT OR Apache-2.0
# Run with the Koloq toolchain on PATH (koloq, kqvm).
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
koloq build -C "$ROOT_DIR" -p monitor && exec kqvm "$ROOT_DIR/target/debug/monitor.kqx" "$@"
