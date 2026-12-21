[Chinese translation](README_zh.md)

# Qwen3.8-Flash-Next on four NVIDIA A100 GPUs

`serve-qwen38-bf16-4gpu.sh` launches the local BF16 checkpoint on A100 GPUs 0-3.
It keeps the full multimodal model and native 262,144-token context, enables
TP+expert parallelism, prefix caching, and MTP speculative decoding.
The checkpoint's PLE table is offloaded to pinned host memory; the model weights
remain BF16. No quantization or model pruning is used.

The default uses three draft steps at every batch size. Set
`SPECULATIVE_CONFIG` to a JSON object to test another vLLM speculative-decoding
configuration. Drafts are verified by the target model. `OMP_NUM_THREADS`
defaults to 1 to reduce CPU spin contention in the multi-process GPU workers.
QSA prefill uses a 256 MiB logits workspace by default and chunks large inputs
to stay within it. Override `VLLM_SPARSE_INDEXER_MAX_LOGITS_MB` to change this
memory/performance tradeoff. This does not cap the number of images per prompt.

The launcher installs `nvcc-compat.sh` under a user-owned CUDA overlay. On the
validated CUDA 12.2 system image, PyTorch/FlashInfer use CUDA 12.9 headers while the system
NVCC is 12.2; FlashInfer passes `--compress-mode=size`, which NVCC 12.2 does not
recognize. The wrapper removes only this cubin compression-mode option and keeps
the sampling kernels and all numerical compiler flags unchanged. Set
`NVCC_COMPAT=0` to bypass the overlay on a compatible system toolkit.

The defaults bind to `127.0.0.1:8000`, use a 16-sequence scheduler limit, and
allow 8,192 batched prefill tokens with a 0.97 GPU memory utilization target so
the full context has sufficient KV cache. No per-prompt image-count cap is
added. Override `HOST`, `PORT`, `MAX_NUM_SEQS`,
`MAX_NUM_BATCHED_TOKENS`, or `GPU_MEMORY_UTILIZATION` when measuring a different
serving profile. `CPU_OFFLOAD_GB` optionally enables additional per-GPU weight
offload if startup needs more memory; this preserves weight values but can lower
decode speed.

The local checkpoint is about 335.28 GiB. The PLE host offload is important on
four 80 GB cards; monitor host memory and GPU memory while the model loads.
Keep the model path unchanged while the service is running.
