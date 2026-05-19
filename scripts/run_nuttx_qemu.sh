#!/usr/bin/env bash
set -euo pipefail

NUTTX_HOME="${NUTTX_HOME:-/opt/nuttxspace}"
cd "${NUTTX_HOME}/nuttx"

cat <<'EOF'
NuttX QEMU is starting.
At the nsh> prompt, run:
  jitter_bench 10000 2500
To capture CSV from Docker on the host, use:
  docker compose run --rm nuttx-run | tee results/nuttx_jitter_raw.log
  python3 scripts/extract_nuttx_csv.py --input results/nuttx_jitter_raw.log --output results/nuttx_jitter.csv
Exit QEMU with Ctrl+A then X.
EOF

qemu-system-arm \
  -M lm3s6965evb \
  -cpu cortex-m3 \
  -nographic \
  -kernel nuttx
