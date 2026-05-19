#!/usr/bin/env bash
set -euo pipefail

NUTTX_HOME="${NUTTX_HOME:-/opt/nuttxspace}"
NUTTX_VERSION="${NUTTX_VERSION:-12.5.1}"

mkdir -p "${NUTTX_HOME}"

if [ ! -d "${NUTTX_HOME}/nuttx/.git" ]; then
  git clone --branch "nuttx-${NUTTX_VERSION}" --depth 1 https://github.com/apache/nuttx.git "${NUTTX_HOME}/nuttx"
fi

if [ ! -d "${NUTTX_HOME}/apps/.git" ]; then
  git clone --branch "nuttx-${NUTTX_VERSION}" --depth 1 https://github.com/apache/nuttx-apps.git "${NUTTX_HOME}/apps"
fi
