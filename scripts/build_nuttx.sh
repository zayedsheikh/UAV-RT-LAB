#!/usr/bin/env bash
set -euo pipefail

NUTTX_HOME="${NUTTX_HOME:-/opt/nuttxspace}"
cd "${NUTTX_HOME}/nuttx"

./tools/configure.sh -l lm3s6965-ek:qemu-flat

python3 - <<'PY'
from pathlib import Path

config_path = Path(".config")
settings = {
    "CONFIG_CLOCK_MONOTONIC": "y",
    "CONFIG_LIBC_FLOATINGPOINT": "y",
    "CONFIG_USEC_PER_TICK": "100",
    "CONFIG_BINFMT_DISABLE": "y",
    "CONFIG_BINFMT_ELF_RELOCATABLE": None,
    "CONFIG_BINFMT_LOADABLE": None,
    "CONFIG_BOARDCTL_APP_SYMTAB": None,
    "CONFIG_ELF": None,
    "CONFIG_MODULE": None,
    "CONFIG_SCHED_WAITPID": "y",
    "CONFIG_CUSTOM_APPS_JITTER_BENCH": "y",
}

lines = config_path.read_text(encoding="utf-8").splitlines()
seen = set()
updated = []

for line in lines:
    replaced = False
    for key, value in settings.items():
        if line == f"# {key} is not set" or line.startswith(f"{key}="):
            if value is None:
                updated.append(f"# {key} is not set")
            else:
                updated.append(f"{key}={value}")
            seen.add(key)
            replaced = True
            break
    if not replaced:
        updated.append(line)

for key, value in settings.items():
    if key not in seen:
        if value is None:
            updated.append(f"# {key} is not set")
        else:
            updated.append(f"{key}={value}")

config_path.write_text("\n".join(updated) + "\n", encoding="utf-8")
PY

make olddefconfig
make -j"$(nproc)"
