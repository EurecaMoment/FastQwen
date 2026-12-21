[English](README.md)

# vLLM 假装机器

`vllm-mock-engine` 机器的压力测试是一个小型的机器侧流程.
报道了大量的准备响应,
预填即时,并发出随机解码令牌,直到每个请求达到
其他 `max_tokens` 要求采样或提示记录检查的请求得到随机
标签: 标签 标签

前端必须拥有握手插座.先开始前端,然后开始
具有相同的握手地址的假发动机.

## 启动模拟引擎

```bash
cargo run -p vllm-mock-engine -- \
  --handshake-address tcp://127.0.0.1:29550 \
  --engine-count 1 \
  --output-token-chunk-size 1 \
  --vocab-size 32000 \
  --seed 0 \
  --log-requests
```

有用的:

- `--engine-count`必须与前端的预期数据平行引擎相匹配
  计数.
- `--output-token-chunk-size` 控制一个代币ID的数量
  `EngineCoreOutput`;对于 MTP/spec-decode,值超过1是有用的
  模拟前端测试.
- `--vocab-size`应保持在使用的模型的代币化词汇中
  在前端.

停止使用Ctrl-C.

## 腐蚀前端

终端1号:

```bash
cargo run --bin vllm-rs -- serve Qwen/Qwen3-0.6B \
  --data-parallel-size 1 \
  --data-parallel-size-local 0 \
  --handshake-port 29550
```

终端2:

```bash
cargo run -p vllm-mock-engine -- \
  --handshake-address tcp://127.0.0.1:29550
```

对于多个模拟发动机,设置两侧的数量相同:

```bash
cargo run --bin vllm-rs -- serve Qwen/Qwen3-0.6B \
  --data-parallel-size 4 \
  --data-parallel-size-local 0 \
  --handshake-port 29550

cargo run -p vllm-mock-engine -- \
  --handshake-address tcp://127.0.0.1:29550 \
  --engine-count 4
```

## Python 前端

使用`vllm serve`与`--data-parallel-size-local 0`,使Python过程运行
作为一个frontend/API服务器,并等待外部发动机在
`--data-parallel-rpc-port`.

终端1号:

```bash
vllm serve Qwen/Qwen3-0.6B \
  --data-parallel-address 127.0.0.1 \
  --data-parallel-rpc-port 29550 \
  --data-parallel-size 1 \
  --data-parallel-size-local 0
```

终端2:

```bash
cargo run -p vllm-mock-engine -- \
  --handshake-address tcp://127.0.0.1:29550
```

## 要求吸烟

在前端都准备好后:

```bash
curl http://127.0.0.1:8000/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{
    "model": "Qwen/Qwen3-0.6B",
    "messages": [{"role": "user", "content": "hello"}],
    "max_tokens": 16,
    "stream": true
  }'
```

总是通过`max_tokens`;假装发动机按长度停止.
