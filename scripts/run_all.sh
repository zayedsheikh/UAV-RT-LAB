#!/usr/bin/env bash
set -euo pipefail

make clean-results
make linux-run
make nuttx-capture
make analyze

printf '\nDone. Results are in the results directory.\n'
printf 'Open results/summary_table.md, results/max_jitter_bar.png, and results/latency_pdf.png.\n'
