#!/usr/bin/env bash
set -euo pipefail

ITERATIONS="${1:-2000}"
PERIOD_US="${2:-2500}"

mkdir -p results

python3 scripts/capture_nuttx_qemu.py \
  --iterations "${ITERATIONS}" \
  --period-us "${PERIOD_US}" \
  --output results/nuttx_jitter_raw.log
