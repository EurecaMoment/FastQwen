[English](README.md)

# 门前线

这是vLLM的Rust drop-in替代前端.目前的目标是重建Rust的北向服务层,同时通过ZMQ通过现有发动机边界与核心PythonZZvLLM发动机过程进行交谈.

我们正在努力从python前端增加更多的功能.

在转移到主vllm repo之前,查看<https://github.com/Inferact/vllm-frontend-rs>的原始提交历史.

## 建筑

组件是由多个盒子组成的货物工作空间,层次由下到上:

```text
┌─────────────────────────────────┐
│  vllm-cmd / vllm-rs             │  CLI entrypoint:
│                                 │  Python vLLM frontend subprocess
│                                 │  Rust managed-engine serve mode
│                                 │  Engine-free render mode
├─────────────────────────────────┤
│  vllm-server                    │  OpenAI-compatible HTTP API (axum)
├─────────────────────────────────┤
│  vllm-chat                      │  Chat completions: template rendering,
│                                 │  structured assistant events,
│                                 │  reasoning & tool parsing
├─────────────────────────────────┤
│  vllm-text                      │  Tokenizer & incremental detokenizer
├─────────────────────────────────┤
│  vllm-llm                       │  Thin token-in/token-out facade over
│                                 │  the engine client
├─────────────────────────────────┤
│  vllm-engine-core-client        │  ZMQ transport + MessagePack protocol
│                                 │  for the headless vLLM engine
└─────────────────────────────────┘
```

`vllm-rs`作为Rust前端子工艺集成到Python `vllm`中.
Python拥有进程启动,并作为Python监督的员工启动了Rust API服务器,
将继承的听声插座和运输地址传递到`vllm-rs`中.

例如:

```bash
VLLM_USE_RUST_FRONTEND=1 vllm serve Qwen/Qwen3-0.6B
```

为了揭示Rust前端的gRPC推断,控制和提供服务,
添加`--grpc-port`. HTTP 听器仍然在`--port`上:

```bash
VLLM_USE_RUST_FRONTEND=1 vllm serve Qwen/Qwen3-0.6B \
  --host 127.0.0.1 --port 8000 --grpc-port 50051
```

语音响应器 语音 `--host` 像 HTTP,或在 `127.0.0.1` 当HTTP使用时
`--uds` 当HTTP使用TCP时,其端口和gRPC端口必须不同,除非
要求具有`0`的自动分配端口.

这也与Python监督的混合数据并行性工作.
前端工艺,不能与`--headless`结合,或
`--data-parallel-multi-port-external-lb`.

单独的`vllm serve MODEL --grpc --port 50051`命令启动了Python
SMG  `VllmEngine` 果听器将显示了
`vllm.Inference` 现在 `vllm.Control` 其他 `vllm.Render` 服务与HTTP相对.
gRPC API;`--grpc`和`--grpc-port`是相互排斥的.

### gRPC健康检查

收听器还提供`grpc.health.v1.Health`.
使用`liveness`服务,以便保持活力,并使用`readiness`为准备.
[腐蚀前端gRPC健康检查](../docs/deployment/k8s.md#rust-frontend-grpc-health-checks).

### RL重量同步

通过`VLLM_SERVER_DEV_MODE=1`,Rust前端支持HTTP权重转移
采用`HTTPVLLMWeightSyncClient`的生命周期:启动,启动更新,
它还支持草案模型.
更新和版本跟踪的`/update_weight_version`和`/weight_info`.

对于训练者侧使用,请参见[IPC](../examples/rl/rlhf_http_ipc.py)和
[NCCL](../examples/rl/rlhf_http_nccl.py)的例子. 配置重量转移
在更新期间,服务器的后端和暂停生成,如图.

### 外部发动机

当`vllm-rs serve`发动机使用`--data-parallel-size-local 0`时,Python可以独立运行
在其他地方启动,这个节点应该运行只有Rust前端.前端仍然使用
全球`--data-parallel-size`,以确定它预计将加入共享握手的发动机.

```bash
vllm serve Qwen/Qwen3-0.6B \
  --headless \
  --data-parallel-address 127.0.0.1 \
  --data-parallel-rpc-port 62100 \
  --data-parallel-size 1 \
  --data-parallel-size-local 1
```

然后启动Rust前端服务器:

```bash
vllm-rs serve Qwen/Qwen3-0.6B \
  --data-parallel-address 127.0.0.1 \
  --data-parallel-rpc-port 62100 \
  --data-parallel-size 1 \
  --data-parallel-size-local 0
```

为了单独建造`vllm-rs`:

```bash
# from the local checkout
./tools/build_rust.sh
```

### 混合和外部DP负载平衡

像`vllm serve`一样 (见 [数据并行部署](../docs/serving/data_parallel_deployment.md)),`vllm-rs serve`可以运行每节点一个Rust前端,只为节点的数据并行行行列服务,上游负载平衡器在节点之间传播请求.每个节点通过全球`--data-parallel-size`,拥有0级的节点地址为`--data-parallel-address`和相同的明确`--data-parallel-rpc-port`.因为所有引擎加入了0级前端的握手. 在MoE模型中,排列-0前端也运行DP协调器.

```bash
# Node 0: ranks 0-1
vllm-rs serve <moe-model> \
  --data-parallel-size 4 --data-parallel-size-local 2 --data-parallel-hybrid-lb \
  --data-parallel-address 10.0.0.1 --data-parallel-rpc-port 13345
# Node 1: ranks 2-3
vllm-rs serve <moe-model> \
  --data-parallel-size 4 --data-parallel-size-local 2 --data-parallel-start-rank 2 \
  --data-parallel-address 10.0.0.1 --data-parallel-rpc-port 13345
```

对于外部负载平衡,使用`--data-parallel-rank <rank>`启动一个`vllm-rs serve`. 请求可以用`X-data-parallel-rank`标题固定在前端的排列中之一,该标题取全球排列.与`vllm serve`不同,`--data-parallel-rpc-port`没有默认的排列,并且排列不从`--nnodes`/`--node-rank`推断.

### 无发动机染器

没有启动或连接的`vllm-rs render`提供请求预处理
对于Python推断引擎:

```bash
cargo run --manifest-path rust/Cargo.toml -p vllm-cmd --release -- \
  render Qwen/Qwen3-32B \
  --host 127.0.0.1 --max-model-len 32768
```

它暴露于`/v1/chat/completions/render`和`/v1/completions/render`.
标记器,模型和处理器配置文件加载;模型权重,
不需要PyTorch和vLLM核.

在多模式模型中,聊天染和预处理图像,视频和
视频,并将它们作为  `features` 否则, `/inference/v1/generate`
采用了Python染API的格式.
`--dtype`,必须与发动机相同:`auto` (默认) 遵循以下方式:
在bfloat16中运行 float32检查站,如vLLM,但不同于
vLLM 它不看重量或GPU,所以通过发动机的dtype
设置`--max-model-len`到发动机的,一些图像
处理器将图像尺寸调整到适合文本.大图像使得`features`大;
生成服务器可能需要上述`VLLM_HTTP_MAX_REQUEST_BODY_SIZE`
默认的32米B接受它们.
`"mm_payload": "none"` 在一个染请求中,只获取项目哈希,
设置区间,例如为缓存知性路由;此类响应不能
通过`--language-model-only`跳过多模式
处理,并将`--limit-mm-per-prompt`设置在发动机的极限,
投资者拒绝相同的请求.

通过`--lora-modules name=path ...`以接受LoRA适配器名称作为请求
`model`;染不加载适配器的重量,适配器名称是
通过以产生.

为了提供HTTPS,请通过`--ssl-certfile`. 如果证书和私钥是
在单独的文件中,通过`--ssl-keyfile`为关键;否则关键将从
证书文件.对于mTLS,用CA通过`--ssl-ca-certs`
捆绑并设置`--ssl-cert-reqs`到`1` (可选) 或`2`
使用`--ssl-ciphers`来取消默认的
开放SSL密码列表.

```bash
# Combined PEM (cert + key in one file):
vllm-rs \
  render Qwen/Qwen3-32B \
  --host 127.0.0.1 --max-model-len 32768 \
  --ssl-certfile /path/to/combined.pem

# Separate cert and key files:
vllm-rs \
  render Qwen/Qwen3-32B \
  --host 127.0.0.1 --max-model-len 32768 \
  --ssl-certfile /path/to/cert.pem --ssl-keyfile /path/to/key.pem
```

转换终端返回使用的公共代币`GenerateRequest`
的 `/inference/v1/generate` 聊天染响应或一个项目
通过完成的回复,可提交到该终点,
改变自己的领域.

呈现和推断路径使用相同的`vllm-chat`和`vllm-text`
要求准备逻辑;在发动机提交之前,染模式停止.
工具调用和推理解析器默认使用基于模型的自动检测. 使用
`--tool-call-parser` 其他 `--reasoning-parser` 取消选择中的任何一种;
统一分分类器需要对两种选项进行相同的选择.

```bash
curl http://127.0.0.1:8000/v1/chat/completions/render \
  -H "Content-Type: application/json" \
  -d '{
    "model": "Qwen/Qwen3-32B",
    "messages": [{"role": "user", "content": "Hello"}],
    "max_completion_tokens": 16
  }'
```

通过`--grpc-port`,同时在`vllm.Render`上提供`--host`gRPC服务.
`Render.RenderChat`将聊天请求转化为快速代币ID加上
设置呈现决策 (结构化输出限制,推理门,
客户将其复制到 `vllm.GenerateRequest` 中.
对于`Inference.Generate`,见 [`render.proto`](proto/render.proto).

### 举例要求

在完整前端启动路径之后,你可以使用任何OpenAI兼容的
客户端对推断终点:

```bash
curl http://127.0.0.1:8000/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{
    "model": "Qwen/Qwen3-0.6B",
    "messages": [{"role": "user", "content": "What is the capital of France?"}],
    "stream": true
  }'
```
