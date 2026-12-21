[English](README.md)

# `vllm-rs` CLI快速启动

启动Qwen3使用一个管理的`vllm-rs serve`命令,从 repo 根开始:

```bash
HF_HUB_OFFLINE=1 \
VLLM_CPU_KVCACHE_SPACE=2 \
VLLM_HOST_IP=127.0.0.1 \
VLLM_LOOPBACK_IP=127.0.0.1 \
cargo run --bin vllm-rs -- serve \
  Qwen/Qwen3-0.6B \
  --python ../vllm/.venv/bin/python \
  --max-model-len 512 \
  -- \
  --dtype float16
```

这发射:

- 一个经营的无头Python `vllm`引擎
- 在`127.0.0.1:8000`上使用的Rust OpenAI兼容前端

所有Python发动机参数都必须在`--`之后放置.`--`之前的参数由Rust解析
在前端本身.

然后可以将OpenAI类型的请求发送到Rust前端:

```bash
curl http://127.0.0.1:8000/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{
    "model": "Qwen/Qwen3-0.6B",
    "messages": [{"role": "user", "content": "What is the capital of France?"}],
    "stream": true
  }'
```

如果您已经开始无头`vllm`,请使用`frontend`:

```bash
cargo run --bin vllm-rs -- frontend \
  --handshake-address tcp://127.0.0.1:62100 \
  Qwen/Qwen3-0.6B
```
