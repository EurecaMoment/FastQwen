[English](README.md)

# 服务器烟雾测试

启动一个新的无头`vllm`发动机:

```bash
source ../vllm/.venv/bin/activate
HF_HUB_OFFLINE=1 \
VLLM_LOGGING_LEVEL=DEBUG \
VLLM_CPU_KVCACHE_SPACE=2 \
VLLM_HOST_IP=127.0.0.1 \
VLLM_LOOPBACK_IP=127.0.0.1 \
python3 -m vllm.entrypoints.cli.main serve Qwen/Qwen3-0.6B \
  --headless \
  --data-parallel-address 127.0.0.1 \
  --data-parallel-rpc-port 62100 \
  --data-parallel-size-local 1 \
  --max-model-len 512 \
  --dtype float16
```

运行Rust服务器烟雾测试:

```bash
cargo run -p vllm-server --example external_engine_openai_qwen -- \
  --handshake-address tcp://127.0.0.1:62100
```

这种例子将Rust OpenAI兼容的服务器启动在短暂的本地端口上,
通过`async-openai` Rust客户端连接到它,列出模型,然后检查
通过流媒体的聊天完成,就会产生助理角色,最后的答案.
这种例子是故意使用
标准的`async-openai`打字`create_stream`API而不是BYOT,所以它是
尽管有,但不检查非标准的`reasoning_content`场
服务器可能会发射它,例如Qwen3.
使用`vllm-chat`烟雾测试或`vllm-server`
路线测试.

重要:每次执行烟雾测试,重新启动`vllm`.
在客户端关闭后,发动机无法安全地处理前端连接.
