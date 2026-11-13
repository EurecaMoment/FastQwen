#!/usr/bin/env bash
set -euo pipefail

MODEL_PATH="${MODEL_PATH:-/home/jiangbaoyang/HuggingFace-Download-Accelerator/hf_hub/Qwen3.8-Flash-Next}"
VLLM_BIN="${VLLM_BIN:-/home/jiangbaoyang/anaconda3/envs/vllm/bin/vllm}"
CUDA_VISIBLE_DEVICES="${CUDA_VISIBLE_DEVICES:-0,1,2,3}"
HOST="${HOST:-127.0.0.1}"
PORT="${PORT:-8000}"
GPU_MEMORY_UTILIZATION="${GPU_MEMORY_UTILIZATION:-0.97}"
MAX_NUM_SEQS="${MAX_NUM_SEQS:-16}"
MAX_NUM_BATCHED_TOKENS="${MAX_NUM_BATCHED_TOKENS:-8192}"
SPECULATIVE_CONFIG="${SPECULATIVE_CONFIG:-}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

if [[ -z "$SPECULATIVE_CONFIG" ]]; then
    SPECULATIVE_CONFIG='{"method":"mtp","num_speculative_tokens":3}'
fi

if [[ "${NVCC_COMPAT:-1}" == "1" ]]; then
    CUDA_COMPAT_HOME="${CUDA_COMPAT_HOME:-/home/jiangbaoyang/fastqwen-g3006/cuda-compat}"
    if [[ ! -f "$SCRIPT_DIR/nvcc-compat.sh" ]]; then
        printf 'Missing NVCC compatibility wrapper: %s/nvcc-compat.sh\n' "$SCRIPT_DIR" >&2
        exit 2
    fi
    mkdir -p "$CUDA_COMPAT_HOME/bin"
    install -m 755 "$SCRIPT_DIR/nvcc-compat.sh" "$CUDA_COMPAT_HOME/bin/nvcc"
    for component in include lib64 nvvm; do
        target="$CUDA_COMPAT_HOME/$component"
        if [[ ! -e "$target" && ! -L "$target" ]]; then
            ln -s "/usr/local/cuda/$component" "$target"
        fi
        if [[ ! -e "$target" ]]; then
            printf 'CUDA compatibility path is unavailable: %s\n' "$target" >&2
            exit 2
        fi
    done
    export CUDA_HOME="$CUDA_COMPAT_HOME"
    export CUDA_PATH="$CUDA_COMPAT_HOME"
    export CUDACXX="$CUDA_COMPAT_HOME/bin/nvcc"
    export PATH="$CUDA_COMPAT_HOME/bin:$PATH"
fi

IFS=, read -r -a gpu_ids <<< "$CUDA_VISIBLE_DEVICES"
if [[ "${#gpu_ids[@]}" -ne 4 ]]; then
    printf 'Expected four visible GPUs; got CUDA_VISIBLE_DEVICES=%s\n' "$CUDA_VISIBLE_DEVICES" >&2
    exit 2
fi
if [[ ! -f "$MODEL_PATH/config.json" ]]; then
    printf 'Model config not found: %s/config.json\n' "$MODEL_PATH" >&2
    exit 2
fi
if [[ ! -x "$VLLM_BIN" ]]; then
    printf 'vLLM executable not found: %s\n' "$VLLM_BIN" >&2
    exit 2
fi

export CUDA_VISIBLE_DEVICES
export VLLM_ENGINE_READY_TIMEOUT_S="${VLLM_ENGINE_READY_TIMEOUT_S:-1800}"
export OMP_NUM_THREADS="${OMP_NUM_THREADS:-1}"
export VLLM_SPARSE_INDEXER_MAX_LOGITS_MB="${VLLM_SPARSE_INDEXER_MAX_LOGITS_MB:-256}"

args=(
    serve "$MODEL_PATH"
    --host "$HOST"
    --port "$PORT"
    --served-model-name "${SERVED_MODEL_NAME:-Qwen3.8-Flash-Next}"
    --tensor-parallel-size 4
    --enable-expert-parallel
    --dtype bfloat16
    --max-model-len 262144
    --gpu-memory-utilization "$GPU_MEMORY_UTILIZATION"
    --max-num-seqs "$MAX_NUM_SEQS"
    --max-num-batched-tokens "$MAX_NUM_BATCHED_TOKENS"
    --enable-prefix-caching
    --engram-config '{"cpu_offload":true}'
    --speculative-config "$SPECULATIVE_CONFIG"
    --enable-auto-tool-choice
    --tool-call-parser qwen3_coder
    --reasoning-parser qwen3
)

if [[ "${CPU_OFFLOAD_GB:-0}" != "0" ]]; then
    args+=(--cpu-offload-gb "$CPU_OFFLOAD_GB")
fi

exec "$VLLM_BIN" "${args[@]}"
