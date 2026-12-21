[English](README.md)

# 聊天烟雾测试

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

通过`vllm-chat`接口运行Rust聊天烟雾测试:

```bash
cargo run -p vllm-chat --example external_engine_chat_qwen -- \
  --handshake-address tcp://127.0.0.1:62100 \
  --host 127.0.0.1 \
  --prompt 'What is the capital of France? Answer with one word.'
```

现在的例子是默认的 `Qwen/Qwen3-0.6B` 现在的电流 `vllm-chat`
要求模型始终是文本的首选,支持简单字符串内容或
OpenAI 输出侧现在发射结构助理
支持模型的推理块.
它使用了Rust 技术,
标记器本身的`tokenizers`库,加上标准的Hugging Face
配置文件来加载聊天模板和EOS元数据.

重要:每次执行烟雾测试,重新启动`vllm`.
在客户端关闭后,发动机无法安全地处理前端连接.
