[English](README.md)

# 发动机核烟雾测试

启动无头`vllm`:

```bash
source ../vllm/.venv/bin/activate
HF_HUB_OFFLINE=1 \
VLLM_LOGGING_LEVEL=DEBUG \
VLLM_CPU_KVCACHE_SPACE=2 \
VLLM_HOST_IP=127.0.0.1 \
VLLM_LOOPBACK_IP=127.0.0.1 \
python3 -m vllm.entrypoints.cli.main serve Qwen/Qwen3-0.6B \
  --headless \
  --enable-sleep-mode \
  --data-parallel-address 127.0.0.1 \
  --data-parallel-rpc-port 62100 \
  --data-parallel-size-local 1 \
  --max-model-len 512 \
  --dtype float16
```

通过`vllm-engine-core-client`实用界面进行雾测试:

```bash
cargo run -p vllm-engine-core-client --example external_engine_utility_call -- \
  --handshake-address tcp://127.0.0.1:62100 \
  --host 127.0.0.1
```

如果当前的发动机设置不支持睡眠模式,请跳过`sleep` / `wake_up`部分
烟雾:

```bash
cargo run -p vllm-engine-core-client --example external_engine_utility_call -- \
  --handshake-address tcp://127.0.0.1:62100 \
  --host 127.0.0.1 \
  --skip-sleep-wake
```

通过原油发动机核心请求路径进行Rust烟雾测试,以检测样本的记录记录:

```bash
cargo run -p vllm-engine-core-client --example external_engine_logprobs -- \
  --handshake-address tcp://127.0.0.1:62100 \
  --host 127.0.0.1
```

这种烟雾需要一个小的生成代币`logprobs`有效载荷加上快速检查
这种方法可以使它更长的时间,所以它可以对现实引擎进行直线和aux-frame解码.
而不是将这些有效载荷分解成每位置的语义记录,
原料 ndarray/tensor 电线形状.

重要:每次执行烟雾测试,您必须重新启动`vllm`,因为vLLM引擎无法处理前端关闭和随后重新连接.换句话说,不要再使用现有的`vllm`实例,如果有的话.
