#!/usr/bin/env bash
set -euo pipefail

REAL_NVCC="${REAL_NVCC:-/usr/local/cuda/bin/nvcc}"
args=()
for arg in "$@"; do
    if [[ "$arg" == "--compress-mode=size" ]]; then
        continue
    fi
    args+=("$arg")
done

exec "$REAL_NVCC" "${args[@]}"
