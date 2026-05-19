$ErrorActionPreference = "Stop"

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Write-Host "Docker is not installed or not available in PATH."
    Write-Host "Install Docker Desktop, start it, then run this script again."
    exit 1
}

New-Item -ItemType Directory -Force -Path results | Out-Null

docker compose build
docker compose run --rm lab bash scripts/run_all.sh
