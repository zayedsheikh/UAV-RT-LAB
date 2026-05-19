#!/usr/bin/env bash
set -euo pipefail

NUTTX_HOME="${NUTTX_HOME:-/opt/nuttxspace}"
PROJECT_HOME="${PROJECT_HOME:-/workspace}"
APP_DST="${NUTTX_HOME}/apps/examples/jitter_bench"

mkdir -p "${APP_DST}"
cp "${PROJECT_HOME}/benchmarks/nuttx/jitter_benchmark.c" "${APP_DST}/jitter_benchmark.c"
cp "${PROJECT_HOME}/benchmarks/nuttx/Makefile" "${APP_DST}/Makefile"
cp "${PROJECT_HOME}/benchmarks/nuttx/Kconfig" "${APP_DST}/Kconfig"

if ! grep -q 'examples/jitter_bench' "${NUTTX_HOME}/apps/examples/Make.defs"; then
  printf '\nifeq ($(CONFIG_CUSTOM_APPS_JITTER_BENCH),y)\nCONFIGURED_APPS += $(APPDIR)/examples/jitter_bench\nendif\n' >> "${NUTTX_HOME}/apps/examples/Make.defs"
fi

if [ -f "${NUTTX_HOME}/apps/examples/Kconfig" ]; then
  sed -i '/source "examples\/jitter_bench\/Kconfig"/d' "${NUTTX_HOME}/apps/examples/Kconfig"
  sed -i '\#source "/opt/nuttxspace/apps/examples/jitter_bench/Kconfig"#d' "${NUTTX_HOME}/apps/examples/Kconfig"
fi

if ! grep -q 'source "/opt/nuttxspace/apps/examples/jitter_bench/Kconfig"' "${NUTTX_HOME}/apps/examples/Kconfig"; then
  printf '\nsource "/opt/nuttxspace/apps/examples/jitter_bench/Kconfig"\n' >> "${NUTTX_HOME}/apps/examples/Kconfig"
fi
