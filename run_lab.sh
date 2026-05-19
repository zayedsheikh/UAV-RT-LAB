#!/usr/bin/env bash
set -euo pipefail

if ! command -v docker >/dev/null 2>&1; then
  echo "Docker is not installed or not available in PATH."
  echo "Install Docker Desktop, start it, then run this script again."
  exit 1
fi

mkdir -p results

docker compose build
docker compose run --rm lab bash scripts/run_all.sh
