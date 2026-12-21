[English](README.md)

# 位

高性能的Rust基准客户端为vLLM服务端点.一个随即启动的`vllm bench serve`的下降替代,并行数据集生成,和部分内存上,没有Python在运行时.

```bash
vllm-bench --backend vllm --base-url http://127.0.0.1:8000 \
  --model <model> --dataset-name random \
  --random-input-len 1024 --random-output-len 128 \
  --num-prompts 1000 --max-concurrency 200
```

## 主要内容

- **快**  ~7 ms启动,单个 ~7 MB 静态二进制,没有Python进口.
- ** 尺度**  `Arc<str>` 提示共享 + mimalloc 保持内存<100MB在1400+同时.
- ** 许多数据集**  `random`, `random-mm` (VLM), `sharegpt` , `speed-bench`和任何HuggingFace数据集.
- 许多后台** 完成,聊天,嵌入,聚合和重新排名.
- 超出单次运行****  concurrency/rate **扫描**, **多次运行 **统计**, ** 多次转换**对话, ** LORA** 多次适配器,和结果 **比较**.
- **稳定状态指标**  throughput/latency在和高原上测量,不包括坡和排水.
- **Parity**  JSON输出方案和时间语义与 Python `vllm bench serve`完全一致.
- **多模拟预处理** `mm-processor`指令测量每阶段VLM预处理延迟与管理无头发动机 (镜子`vllm bench mm-processor`).

### 性能对 Python

| 计量 | Python | 腐蚀 |
| -------- | -------- | ------ |
| 启动时间 | 多秒 (进口vllm + numpy + aiohttp) | ~7 ms |
| 100k 随机提示 (input_len=8192) | 时间表 | 秒 (射线平行) |
| 二进制尺寸 | — | ~7 MB |
| 在1400次同步时的最高存储量 | 高 (GIL+对物体的通用费用) | <100 MB (`Arc<str> `快速分享) |

## 内容

- [安装](#install)
- [快速开始](#quick-start)]
- [使用例](#usage-examples)
- [支持后台](#supported-backends)
- [支持的数据集](#supported-datasets)
- [指标](#metrics)
- [CLI参考](#cli-reference)
- [托克尼斯器支持](#tokenizer-support)
- [输出格式](#output-format)
- [建筑](#architecture)
- [环境变量](#environment-variables)

## 安装

### 预制二进制器 (Linux)

```bash
curl -fsSL https://github.com/vllm-project/vllm-bench/releases/latest/download/vllm-bench-$(uname -m)-linux-musl -o vllm-bench && chmod +x vllm-bench
```

### 与货物

直接从存储库中安装 (从源构建;需要 [Rust](https://rustup.rs/)稳定和C编译器用于本地代币器依赖):

```bash
cargo install --git https://github.com/vllm-project/vllm-bench vllm-bench
```

后来的 `vllm-bench` 选择了包 备忘录也发送了一个 `mock-llm-server` 二进制,所以省略它失败了 `multiple packages with binaries found`. 双进制安装到 `~/.cargo/bin/`

### 从源头构建

要求 [Rust](https://rustup.rs/) (稳定).

```bash
git clone https://github.com/vllm-project/vllm-bench.git
cd vllm-bench
./install.sh            # builds release and installs to ~/.local/bin
# or: ./install.sh --to ~/bin
```

## 快速开始

将其指向正在运行的vLLM服务器,并使用合成提示进行基准:

```bash
vllm-bench \
  --backend vllm \
  --base-url http://127.0.0.1:8000 \
  --model <model-name> \
  --dataset-name random \
  --random-input-len 1024 \
  --random-output-len 128 \
  --num-prompts 1000 \
  --max-concurrency 200
```

> **提示:** 偏好`127.0.0.1`而不是`localhost` 一些系统解决`localhost`至IPv6`::1`,而vLLM只在IPv4上听.

添加`--save-result`来写一个JSON文件,或者`--dry-run`生成和检查数据集而不发送任何请求.

## 用例

<details open>
<summary><b>Generation (completions / chat)</b></summary>

```bash
# Full production-style run with percentile metrics and result file
vllm-bench \
  --backend vllm \
  --base-url http://127.0.0.1:8000 \
  --model nvidia/Kimi-K2.5-NVFP4 \
  --dataset-name random \
  --random-input-len 8192 \
  --random-output-len 1024 \
  --ignore-eos \
  --num-prompts 4096 \
  --percentile-metrics "ttft,tpot,itl,e2el" \
  --save-result \
  --max-concurrency 1400

# Send token IDs instead of text (pure vLLM: skips server-side tokenization,
# exact token counts, faster). Random dataset only.
vllm-bench \
  --backend vllm \
  --base-url http://127.0.0.1:8000 \
  --model <model-name> \
  --dataset-name random \
  --random-input-len 1024 \
  --prompt-token-ids \
  --num-prompts 1000
```

</details>

<details>
<summary><b>Datasets (ShareGPT / HuggingFace / SPEED-Bench)</b></summary>

```bash
# ShareGPT (auto-downloads from HuggingFace on first run, cached afterwards)
vllm-bench \
  --backend openai-chat --base-url http://127.0.0.1:8000 --model <model-name> \
  --dataset-name sharegpt --num-prompts 500 --save-result

# ShareGPT with an explicit local file
vllm-bench \
  --backend openai-chat --base-url http://127.0.0.1:8000 --model <model-name> \
  --dataset-name sharegpt --dataset-path /path/to/ShareGPT_V3.json \
  --num-prompts 500 --save-result

# Any HuggingFace dataset (downloads parquet shards into the standard HF hub
# cache — shared with `hf download` and Python tooling — auto-detects columns)
vllm-bench \
  --backend openai-chat --base-url http://127.0.0.1:8000 --model <model-name> \
  --dataset-name hf --dataset-path allenai/WildChat-4.8M \
  --hf-split train --num-prompts 1000 --save-result

# HuggingFace dataset with subset + fixed output length (LongBench)
vllm-bench \
  --backend openai-chat --base-url http://127.0.0.1:8000 --model <model-name> \
  --dataset-name hf --dataset-path THUDM/LongBench \
  --hf-subset narrativeqa --hf-split test --hf-output-len 512 --num-prompts 200

# Gated HuggingFace dataset (auth via HF_TOKEN or the `hf auth login` token file).
# Private datasets work too when the repo stores native parquet/json/jsonl files.
HF_TOKEN=hf_xxx vllm-bench \
  --backend openai-chat --base-url http://127.0.0.1:8000 --model <model-name> \
  --dataset-name hf --dataset-path lmsys/lmsys-chat-1m \
  --hf-split train --hf-output-len 256 --num-prompts 1000

# SPEED-Bench for speculative decoding evaluation (auto-downloads, cached)
vllm-bench \
  --backend openai-chat --base-url http://127.0.0.1:8000 --model <model-name> \
  --dataset-name speed-bench --speed-bench-config qualitative \
  --num-prompts 200 --output-len 256 --save-result

# SPEED-Bench throughput split with entropy category filter + input truncation
vllm-bench \
  --backend openai-chat --base-url http://127.0.0.1:8000 --model <model-name> \
  --dataset-name speed-bench --speed-bench-config throughput_16k \
  --speed-bench-max-input-len 10240 --speed-bench-category low_entropy \
  --num-prompts 500 --output-len 256 --max-concurrency 200 --save-result
```

</details>

<details>
<summary><b>Multimodal (VLM with synthetic images)</b></summary>

```bash
# One synthetic image per request
vllm-bench \
  --backend openai-chat --base-url http://127.0.0.1:8000 \
  --model Qwen/Qwen2.5-VL-7B-Instruct \
  --dataset-name random-mm \
  --random-input-len 512 --random-output-len 128 --num-prompts 100 \
  --random-mm-base-items-per-request 1 \
  --random-mm-limit-mm-per-prompt '{"image": 1, "video": 0}' \
  --random-mm-bucket-config '{(1024, 800, 1): 1.0}'

# Multiple images per request, mixed resolutions
vllm-bench \
  --backend openai-chat --base-url http://127.0.0.1:8000 \
  --model Qwen/Qwen2.5-VL-7B-Instruct \
  --dataset-name random-mm \
  --random-input-len 256 --random-output-len 128 --num-prompts 50 \
  --random-mm-base-items-per-request 3 \
  --random-mm-limit-mm-per-prompt '{"image": 5, "video": 0}' \
  --random-mm-bucket-config '{(256,256,1): 0.5, (720,1280,1): 0.5}'
```

</details>

<details>
<summary><b>Embedding / Pooling / Rerank</b></summary>

```bash
# Text embedding
vllm-bench \
  --backend openai-embeddings --base-url http://127.0.0.1:8000 \
  --model BAAI/bge-large-en-v1.5 \
  --dataset-name random --random-input-len 512 --num-prompts 1000 \
  --max-concurrency 200 --save-result

# Chat-format embedding (supports multimodal content)
vllm-bench \
  --backend openai-embeddings-chat --base-url http://127.0.0.1:8000 \
  --model BAAI/bge-large-en-v1.5 \
  --dataset-name sharegpt --num-prompts 500 --save-result

# vLLM native pooling endpoint
vllm-bench \
  --backend vllm-pooling --base-url http://127.0.0.1:8000 \
  --model BAAI/bge-large-en-v1.5 \
  --dataset-name random --random-input-len 256 --num-prompts 1000 --save-result

# Rerank (query from dataset, documents via --extra-body)
vllm-bench \
  --backend vllm-rerank --base-url http://127.0.0.1:8000 \
  --model BAAI/bge-reranker-v2-m3 \
  --dataset-name sharegpt --num-prompts 500 \
  --extra-body '{"documents": ["document to rerank"]}' --save-result
```

</details>

<details>
<summary><b>Rate control, ramp-up &amp; goodput</b></summary>

```bash
# Ramp from 10 → 100 RPS with goodput SLO tracking
vllm-bench \
  --backend vllm --base-url http://127.0.0.1:8000 --model <model-name> \
  --num-prompts 2000 \
  --ramp-up-strategy linear --ramp-up-start-rps 10 --ramp-up-end-rps 100 \
  --goodput ttft:200 e2el:5000 \
  --save-result

# Fixed Poisson arrival rate at 50 RPS
vllm-bench \
  --backend vllm --base-url http://127.0.0.1:8000 --model <model-name> \
  --num-prompts 2000 --request-rate 50 --burstiness 1.0
```

</details>

<details>
<summary><b>Sweep — find the optimal concurrency / rate</b></summary>

```bash
# Sweep over concurrency values
vllm-bench \
  --backend vllm --base-url http://127.0.0.1:8000 --model <model-name> \
  --num-prompts 500 \
  --sweep-max-concurrency 1,10,50,100,200,500,1000

# Sweep over request rates
vllm-bench \
  --backend vllm --base-url http://127.0.0.1:8000 --model <model-name> \
  --num-prompts 500 \
  --sweep-request-rate 1,10,50,100,inf

# Scale work with concurrency and reset the prefix cache between points
# (--sweep-num-prompts-factor sets num_prompts = concurrency * factor;
#  --reset-prefix-cache requires VLLM_SERVER_DEV_MODE=1 on the server)
vllm-bench \
  --backend vllm --base-url http://127.0.0.1:8000 --model <model-name> \
  --sweep-max-concurrency 1,10,50,100 \
  --sweep-num-prompts-factor 20 \
  --reset-prefix-cache
```

</details>

<details>
<summary><b>Multi-run &amp; comparison</b></summary>

```bash
# Run 5 times, report mean/std/min/max with coefficient of variation
vllm-bench \
  --backend vllm --base-url http://127.0.0.1:8000 --model <model-name> \
  --num-prompts 1000 --max-concurrency 200 --num-runs 5

# Compare two saved result files side-by-side (no server needed)
vllm-bench --compare baseline.json optimized.json
```

</details>

<details>
<summary><b>Multi-turn conversations</b></summary>

```bash
# Synthetic multi-turn (controllable per-turn token lengths)
vllm-bench \
  --backend openai-chat --base-url http://127.0.0.1:8000 --model <model-name> \
  --dataset-name random --multi-turn --multi-turn-num-turns 5 \
  --random-input-len 512 --random-output-len 256 \
  --num-prompts 50 --multi-turn-concurrency 10 \
  --percentile-metrics "ttft,tpot,itl,e2el" --save-result

# Variable turn count per conversation + per-turn input length for turns 1+
vllm-bench \
  --backend openai-chat --base-url http://127.0.0.1:8000 --model <model-name> \
  --dataset-name random --multi-turn \
  --multi-turn-min-turns 2 --multi-turn-max-turns 8 \
  --random-input-len 2048 --per-turn-input-len 256 --random-output-len 128 \
  --num-prompts 100 --multi-turn-concurrency 20

# ShareGPT conversations (loads all turns, not just the first two)
vllm-bench \
  --backend openai-chat --base-url http://127.0.0.1:8000 --model <model-name> \
  --dataset-name sharegpt --multi-turn \
  --num-prompts 50 --multi-turn-concurrency 10 --save-result

# Think time between turns
vllm-bench \
  --backend openai-chat --base-url http://127.0.0.1:8000 --model <model-name> \
  --multi-turn --multi-turn-num-turns 3 --multi-turn-delay-ms 500 \
  --num-prompts 100 --multi-turn-concurrency 20
```

</details>

<details>
<summary><b>LoRA multi-adapter</b></summary>

```bash
# Distribute requests across N adapters registered on the server.
# --model stays the BASE model (tokenizer / readiness / /tokenize use it);
# the per-request `model` field is rewritten to one of --lora-modules.
vllm-bench \
  --backend openai-chat --base-url http://127.0.0.1:8000 \
  --model Qwen/Qwen3-30B-A3B \
  --lora-modules sql-lora-1 sql-lora-2 sql-lora-3 sql-lora-4 \
                 sql-lora-5 sql-lora-6 sql-lora-7 sql-lora-8 \
  --lora-assignment random \
  --dataset-name random --random-input-len 1024 --random-output-len 256 \
  --num-prompts 1000 --max-concurrency 64 --save-result

# Deterministic round-robin assignment (request i -> adapter[i % N])
vllm-bench \
  --backend openai-chat --base-url http://127.0.0.1:8000 \
  --model Qwen/Qwen3-30B-A3B \
  --lora-modules sql-lora-1 sql-lora-2 sql-lora-3 sql-lora-4 \
  --lora-assignment round-robin \
  --dataset-name random --num-prompts 1000
```

服务器侧 启动vLLM使用`--enable-lora`和每个适配器的`name=path`对:

```bash
vllm serve <base-model> \
  --enable-lora --max-loras 8 --max-lora-rank 16 \
  --lora-modules \
    sql-lora-1=jeeejeee/qwen3-moe-text2sql-spider \
    sql-lora-2=jeeejeee/qwen3-moe-text2sql-spider \
    ...
```

设置`--max-loras` ≥适配器名称数以保持所有居民 (清洁稳定状态数字) 或更低以强调LoRA交换路径.

</details>

<details>
<summary><b>Profiling &amp; dry-run</b></summary>

```bash
# Trigger vLLM server-side profiling (start before, stop after the benchmark)
vllm-bench \
  --backend vllm --base-url http://127.0.0.1:8000 --model <model-name> \
  --num-prompts 100 --profile

# Defer profiling until the server batch is full, then capture for 10s
vllm-bench \
  --backend vllm --base-url http://127.0.0.1:8000 --model <model-name> \
  --num-prompts 2000 --max-concurrency 256 \
  --profile --profile-batch-threshold 200 --profile-duration 10

# Dry run: generate dataset, print stats, send nothing
vllm-bench \
  --model <model-name> --num-prompts 100000 --random-input-len 8192 --dry-run
```

</details>

<details>
<summary><b>Multimodal preprocessing (offline)</b></summary>

`mm-processor`子指令对多模拟预加工流程进行了基准测量
它本身 (媒体检索 → 按modality预处理 → 快速扩展),反射
`vllm bench mm-processor` 它们会产生一个无头的 Python 发动机 (实物)
没有需要服务端点和每个阶段的报告
时间 (mean/median/std/percentiles) 加上端到端延迟.

```bash
vllm-bench mm-processor \
  --model Qwen/Qwen2.5-VL-7B-Instruct \
  --num-prompts 100 --num-warmups 5 \
  --random-input-len 512 --random-output-len 128 \
  --random-mm-base-items-per-request 1 \
  --random-mm-limit-mm-per-prompt '{"image": 1, "video": 0}' \
  --random-mm-bucket-config '{(1024, 800, 1): 1.0}' \
  --metric-percentiles "50,90,99" \
  --output-json mm_processor_stats.json
```

`--max-concurrency`默认为 `1`,与 Python的序列驱动器相匹配;将其提高
测量同时服务式工作负载.

</details>

## 支持的背景

### 世代

| 后端 | API终点 | 描述 |
| --------- | ------------- | ------------- |
| `vllm` / `openai` | `/v1/completions` | 与OpenAI兼容的完成 (流媒体) |
| `openai-chat` | `/v1/chat/completions` | 与OpenAI兼容的聊天完成 (流媒体,多模式) |
| `openai-responses` | `/v1/responses` | OpenAI响应 API (流媒体;推理分数对TTFT和ITL) |

### 嵌入/集成

| 后端 | API终点 | 描述 |
| --------- | ------------- | ------------- |
| `openai-embeddings` | `/v1/embeddings` | 文本嵌入 (接受文本或代币ID) |
| `openai-embeddings-chat` | `/v1/embeddings` | 聊天格式嵌入 (支持多模式内容) |
| `vllm-pooling` | `/pooling` | vLLM本地聚合终点 |
| `vllm-rerank` | `/v1/rerank` | vLLM重新排名 (从快速查询,通过 `--extra-body` 查询文件) |

汇集后台是非流媒体的,只报告E2EL (端到端延迟). `--dataset-name sharegpt` 或 `hf` 基于文本的 embedding/rerank 基准指标或 `random` 基于代币ID的嵌入基准.

## 支持的数据集

| 数据集 | 描述 |
| --------- | ------------- |
| `random` | 具有符号长度精确匹配的合成提示 (默认) |
| `random-mm` | 用于VLM基准测量使用随机JPEG图像的合成多模式提示 (需要`openai-chat`) |
| `sharegpt` | 从 ShareGPT 的真实对话 (自动从 HuggingFace 下载,或使用 `--dataset-path`) |
| `speed-bench` | NVIDIA SPEED-Bench用于投机式解码评估 (自动下载,11类) |
| `hf` | 任何HuggingFace数据集,包含公园数据 (通过hf-hub下载公园片段到标准HF-hub缓存中,自动检测chat/text列) |

## 计量

### 后期世代

- **TTFT** (Time to First Token) 请求发送到收到的第一个代币的延迟
- **TPOT** (输出代币的时间) 输出代码之间的平均时间
- **ITL** (代码间延迟) 每代码延迟分布
- **E2EL** (端到端延迟) 总请求延迟
- 通过 requests/sec 产量 tokens/sec 峰产量 tokens/sec 总数 tokens/sec
- **竞争力** 最高的同时请求
- **Goodput**  requests/sec满足所有指定SLOs (具有`--goodput`)

### 汇集/嵌入后端

- **E2EL**  总请求延迟 (平均,中位数,STD,百分比)
- 通过输出 requests/sec,输入 tokens/sec
- **竞争力** 最高的同时请求

### 稳定状态指标

当`--max-concurrency`设置并且`--request-rate`是`inf` (闭环模式) 时,基准自动报告一个额外的**稳定状态计量**块.它只测量了在飞行中同步效率保持在`--max-concurrency`的小部分或以上的窗口上.

区块报告了request/input/output/total代币吞吐量加上TTFT (平均,中位数,百分点) 和TPOT (平均 ,中位数 ,P90,P99) 在检测的高原上,以及窗口边界和多少请求落入它.与`--steady-state-threshold` (默认`0.95`) 和`--steady-state-min-window`调整,或者用`--no-steady-state`禁用.结果JSON携带`steady_state`对象 (当不计算时零).

## CLI 参考

运行`vllm-bench --help`以查看权威列表. 下面组列引用.

<details>
<summary><b>Server connection</b></summary>

| 旗 | 默认 | 描述 |
| ------ | --------- | ------------- |
| `--backend` | `openai` | 后端类型 (`vllm`, `openai` , `openai-chat`, `openai-responses`, `openai-embeddings`, `openai-embeddings-chat` , `vllm-pooling` , `vllm-rerank`) |
| `--base-url` | — | 服务器基础URL (过关`--host`/`--port`) |
| `--host` | `127.0.0.1` | 服务器主机 |
| `--port` | `8000` | 服务器端口 |
| `--endpoint` | 汽车 | API 终点路径 (每一个后端自动选择) |
| `--insecure` | `false` | 禁用SSL证书验证 |

</details>

<details>
<summary><b>Model &amp; tokenizer</b></summary>

| 旗 | 默认 | 描述 |
| ------ | --------- | ------------- |
| `--model` | 自动检测 | 车型名称 (如果未删除,则从`/v1/models`中获取) |
| `--served-model-name` | — | 在API请求中使用的模型名称 |
| `--tokenizer` | 同样的模型. | 标记器名称或路径 (支持HF,Tiktoken,服务器倒退) |
| `--tokenizer-mode` | `auto` | 由于Python CLI兼容性被接受,但被忽略 (警告非`auto`):分辨率始终遵循HF `tokenizer.json` → tiktoken →服务器侧 `/tokenize`链,因此`mistral_common` (tekken) 代币化器回归服务器侧代币化 |
| `--trust-remote-code` | `false` | 托运符号的远程代码 |
| `--skip-tokenizer-init` | `false` | 跳过标记器初始化 |

</details>

<details>
<summary><b>Dataset</b></summary>

| 旗 | 默认 | 描述 |
| ------ | --------- | ------------- |
| `--dataset-name` | `random` | 数据集类型 ( `random` 现在 `random-mm` 现在 `sharegpt` 现在 `speed-bench` 现在 `hf` ) |
| `--dataset-path` | — | 输入数据集文件的路径或`hf`的HF数据集ID (如果遗漏,`sharegpt`自动下载;通过合成数据集如`random`被拒绝) |
| `--num-prompts` | `1000` | 需要生成的提示数量 (多转模式的对话) |
| `--max-model-len` | — | 在`prompt_len + output_len`超过本文长度时过请求 |
| `--input-len` | — | 覆盖输入长度 (一般) |
| `--output-len` | — | 覆盖输出长度 (一般) |
| `--no-oversample` | `false` | 如果数据集小于`--num-prompts`,不要过量样本. |
| `--disable-shuffle` | `false` | 不要混动数据集 |
| `--seed` | `0` | 随机种子可再生性 |
| 随机 | | |
| `--random-input-len` | `1024` | 输入符号长度 |
| `--random-output-len` | `128` | 输出符号长度 |
| `--random-prefix-len` | `0` | 分享的前长度 |
| `--random-range-ratio` | `0.0` | 长度杆`r`,范围`[0, 1)`.长度均从`[len×(1−r), len×(1+r)]`样本;`0.0` =准确的目标长度.也接受`'{"input": r1, "output": r2}'`为独立的input/output杆 |
| `--prompt-token-ids` | `false` | 发送提示作为代币ID阵列 (跳过服务器侧代币化,确切计数). 仅随机数据集 |
| **随机多动机** | | |
| `--random-mm-base-items-per-request` | `1` | 按要求的多型项目 (图像) 基本数量 |
| `--random-mm-num-mm-items-range-ratio` | `0.0` | 每个请求的不同项目数量范围比 |
| `--random-mm-limit-mm-per-prompt` | `{"image": 255, "video": 1}` | 常态硬帽 (JSON) |
| `--random-mm-bucket-config` | `{(256,256,1): 0.5, (720,1280,1): 0.5}` | `(height,width,frames)` → 概率 (Python 双重语法;框架=1 =图像) |
| 其他国家: | | |
| `--sharegpt-output-len` | — | 覆盖输出长度 |
| 快速位 | | |
| `--speed-bench-config` | `qualitative` | 分裂 ( `qualitative` 现在 `throughput_1k` 现在, `2k` 现在, `8k` 现在, `16k` 现在, `32k` );别名:  `--speed-bench-dataset-subset` ( Python 名称) |
| `--speed-bench-output-len` | `4096` | 每次请求的输出代币 (与 Python默认匹配) |
| `--speed-bench-category` | — | 按类别进行过 (`low_entropy`,`high_entropy`,`mixed_entropy`,`coding` ,`math` ...) |
| `--speed-bench-max-input-len` | — | 最多为N代币的切断提示 |
| "着脸" | | |
| `--hf-split` | 汽车 | 分裂 (`train`,`test`;`validation`);如果遗漏,则自动检测 |
| `--hf-subset` | — | 名称Subset/config (例如 LongBench 的`narrativeqa`) |
| `--hf-output-len` | — | 所有请求的固定的输出长度 (由数据集衍生的长度) |
| `--hf-text-column` | 汽车 | 包含即时文本的列;自动从常见模式中检测 |

</details>

<details>
<summary><b>Rate control</b></summary>

| 旗 | 默认 | 描述 |
| ------ | --------- | ------------- |
| `--request-rate` | `inf` | 每秒的请求 (`inf` = 一次全部) |
| `--burstiness` | `1.0` | 裂率因子 (1.0 = 鱼类, >1 = 裂) |
| `--max-concurrency` | `num-prompts` | 最多的同时请求 (半年级) |
| `--ramp-up-strategy` | — | 升模式 (`linear`或`exponential`) |
| `--ramp-up-start-rps` | — | 增加要求的起始率 |
| `--ramp-up-end-rps` | — | 终止增长申请率 |

</details>

<details>
<summary><b>Sampling parameters</b></summary>

| 旗 | 描述 |
| ------ | ------------- |
| `--temperature` | 气温 (如果没有设置服务器默认) |
| `--top-p` | 顶部p (核) 样本采集 |
| `--top-k` | 顶级采样 |
| `--min-p` | 最少的样本 |
| `--frequency-penalty` | 频率罚款 |
| `--presence-penalty` | 现场处罚 |
| `--repetition-penalty` | 复制处罚 |

仅有效的后期产品 ( `vllm` 现在 `openai` 现在 `openai-chat` 现在 `openai-responses` );被忽视 pooling/embedding 后面的方向.

</details>

<details>
<summary><b>Output &amp; results</b></summary>

| 旗 | 默认 | 描述 |
| ------ | --------- | ------------- |
| `--save-result` | `false` | 将结果保存到JSON文件中 |
| `--save-detailed` | `false` | 在 JSON (input/output镜头,ITL,文本) 中包含每次请求数据 |
| `--append-result` | `false` | 添加到现有JSON文件 (JSONL格式) |
| `--result-dir` | — | 结果文件目录 |
| `--result-filename` | 汽车 | 定制结果文件名 |
| `--percentile-metrics` | `ttft,tpot,itl,e2el` | 百分比报告的指标 (仅为`e2el`汇总违约情况) |
| `--metric-percentiles` | `99` | 计算百分比值 |
| `--sweep-summary-percentiles` | — | 扫描总结表的额外百分比 (自动添加到计算集中) |
| `--goodput` | — | 对于 goodput 的 SLO 对 (`ttft:100 tpot:50 e2el:500`,在 ms 中的值) |
| `--disable-tqdm` | `false` | 禁用进步 |
| `--label` | — | 结果文件的标签前标 |
| `--metadata` | — | 关键值元数据 (`KEY=VALUE`,可重复) |

</details>

<details>
<summary><b>Request options</b></summary>

| 旗 | 默认 | 描述 |
| ------ | --------- | ------------- |
| `--ignore-eos` | `false` | 忽略EOS代币 (强加全部输出长度) |
| `--logprobs` | — | 每个代币的日志测试数量 |
| `--num-warmups` | `0` | 在基准评估之前的热化要求 |
| `--ready-check-timeout-sec` | `0` | 终点准备时间 (0 = 跳转) |
| `--request-id-prefix` | 自动 (UUID) | 要求身份证的前置 |
| `--header` | — | 额外的标题 (`KEY=VALUE`,可重复) |
| `--extra-body` | — | 额外的JSON体参数 |
| `--dry-run` | `false` | 仅生成数据集,跳过基准 |

</details>

<details>
<summary><b>Steady-state metrics</b></summary>

| 旗 | 默认 | 描述 |
| ------ | --------- | ------------- |
| `--steady-state-threshold` | `0.95` | 稳定状态窗口打开的`--max-concurrency`的部分,范围 (0, 1] |
| `--steady-state-min-window` | 汽车 | 预警装置附加的最低窗口持续时间.默认`max(10, 0.1 × run_duration)` |
| `--no-steady-state` | `false` | 禁用稳定状态指标计算 |

只有当设置`--max-concurrency`,并且`--request-rate`是`inf`时计算.

</details>

<details>
<summary><b>Profiling</b></summary>

| 旗 | 默认 | 描述 |
| ------ | --------- | ------------- |
| `--profile` | `false` | 触发器vLLM服务器侧配置文件 (`/start_profile`之前,`/stop_profile`之后) |
| `--profile-batch-threshold` | — | 延迟配置文件到 `/metrics` 报告 ≥ N 运行请求,然后采集. 要求 `--profile` |
| `--profile-duration` | `5.0` | 需要的时间: `--profile-batch-threshold` |

</details>

<details>
<summary><b>Sweep mode</b></summary>

| 旗 | 默认 | 描述 |
| ------ | --------- | ------------- |
| `--sweep-max-concurrency` | — | 要扫描的逗号分离的同步值 (例如`1,10,50,100,500`) |
| `--sweep-request-rate` | — | 为了扫描,可支持`inf` (例如`1,10,100,inf`) |
| `--sweep-num-prompts-factor` | — | 设置`num_prompts = concurrency × factor`每一个同步扫描点 |
| `--reset-prefix-cache` | `false` | 在每次扫描代之前重新设置服务器的预写缓存 (需要`VLLM_SERVER_DEV_MODE=1`) |

运行指标每值一次,然后打印一个总结表,将吞吐量和延迟在所有扫描点上进行比较,并确定最佳吞吐量配置. 在多转模式中也运行. `--sweep-summary-percentiles` 将额外的 TTFT/TPOT/E2EL列添加到总结中,自动添加任何缺失的百分比分数到计算集合中,因此它们也会出现在结果 JSON 中.

</details>

<details>
<summary><b>Multi-turn conversation benchmark</b></summary>

| 旗 | 默认 | 描述 |
| ------ | --------- | ------------- |
| `--multi-turn` | `false` | 启用多转交谈模式 (需要`--backend openai-chat`) |
| `--multi-turn-num-turns` | `3` | 每次对话的转换 (合成模式) |
| `--multi-turn-min-turns` | `0` | 每次对话的最低转折 (0 =使用`--multi-turn-num-turns`) |
| `--multi-turn-max-turns` | `0` | 每次对话的最大转折 (0 = `--multi-turn-num-turns`合成/未封闭的 ShareGPT) |
| `--multi-turn-concurrency` | — | 同时对话 (`--max-concurrency`或`--num-prompts`的默认设置) |
| `--multi-turn-delay-ms` | `0` | 在 ms 中转换之间的延迟 (模拟用户思考时间) |
| `--per-turn-input-len` | `0` | 输入代币长度为转 1+ (0 =使用`--random-input-len`为所有转) |
| `--multi-turn-prefix-global-ratio` | `0.0` | 在所有对话中共享的每轮输入的部分 (仅是随机数据集) |
| `--multi-turn-prefix-conversation-ratio` | `0.0` | 在每个对话中共享的部分 (仅是随机数据集) |

使用`--multi-turn`,`--num-prompts`控制了**对话**的数量,而不是单个请求.

**它是如何工作的**

- 转一,发送`[user_1]`,获取`assistant_1`
- 转2: 发送`[user_1, assistant_1, user_2]`,获取`assistant_2`
- 转N:发送完整的历史记录 + `user_N` 测量增长文本性能

**数据来源:**

- `--dataset-name random`  具有可控制的每轮代币长度的合成对话.自动设置`min_tokens`以强制输出长度而没有`ignore_eos`.
- `--dataset-name sharegpt` 加载所有转折 (不仅仅是前两转);对有 ≥ 2 个实际转折的输入进行过.
- `--dataset-name hf` 下载了ShareGPT格式的HuggingFace配置,然后像`sharegpt`一样加载.

**前共享** (随机数据集):当`--multi-turn-prefix-global-ratio`或`--multi-turn-prefix-conversation-ratio`为>0时,每轮都会发送一个固定长度的消息 (没有历史积累),由全球前+每次对话前+独特后组成.两个比率必须总和 < 1.0.

**路由器的亲密性:** 每次转换都会发送`X-Session-ID: {conversation_id}`用于KV缓存重复使用后面的vLLM路由器.

** 输出:** 总体指标加上每轮分解 (TTFT/TPOT/ITL/E2EL按轮索引). 预计由于不断增长的文本,TTFT将跨越轮. JSON 包括`per_turn_metrics`阵列.

</details>

<details>
<summary><b>LoRA multi-adapter</b></summary>

| 旗 | 默认 | 描述 |
| ------ | --------- | ------------- |
| `--lora-modules` | — | 在服务器上注册的适配器名称 (`vllm serve --lora-modules name=path`).每个请求的`model`字段被重写为其中一个.可重复 |
| `--lora-assignment` | `random` | 分布: `random` 子,子, ?? 子,子 `--seed` ) 或 `round-robin` (决定性) `i % N` ) |

`--model` 必须保持**基模型其代币器构建提示, `/v1/models` 现在 `/tokenize` 检查,加热,所有人都使用. `model` 领域 completions/chat 有效载荷将重写到分配的适配器 ( vLLM 名称的航线).

**分配范围:**单次模式的请求;**每次对话** (在所有转折中粘贴) 在多次转折模式,以避免在对话中破坏预写缓存重复使用.

**可复制性:**与 `--lora-assignment random` ,同样 `--seed` 子 `--lora-modules` 列表提供相同的请求-to-adapter映射.  Pooling/embedding  LoRA路由仅适用于生成路径.

</details>

<details>
<summary><b>Multi-run &amp; comparison</b></summary>

| 旗 | 默认 | 描述 |
| ------ | --------- | ------------- |
| `--num-runs` | `1` | 运行基准 N 次;报告mean/std/min/max与CV |
| `--compare` | — | 相比两个结果的JSON文件 (跳过基准) |

`--num-runs`汇集了跨行程的指标,并报告了吞吐量稳定性的变化系数 (CV). `--compare`读取两个以前保存的结果文件,并打印了与delta,%变化和improvement/regression标记的diff.

</details>

<details>
<summary><b><code>mm-processor</code> subcommand</b></summary>

在线多模式预处理延迟基准 (镜子`vllm bench mm-processor`). 产生了一个管理的无头Python引擎,并驱动了整个聊天预处理流程.

| 旗 | 默认 | 描述 |
| ------ | --------- | ------------- |
| `--model` | (需要) | 服务的模型和基准 (HF id或本地路径) |
| `--num-prompts` | `10` | 要求加工,不包括热化 |
| `--num-warmups` | `1` | 在时间之前处理和丢弃的热化提示 |
| `--metric-percentiles` | `99` | 报告的逗号分离百分点 |
| `--output-json` | — | 编写总统计数据的路径作为JSON (与Python相同的方案) |
| `--random-input-len` | `1024` | 每个提示的文本输入长度 |
| `--random-output-len` | `128` | 每次提示的预期输出长度 |
| `--random-prefix-len` | `0` | 每个提示的预写符号长度 |
| `--random-range-ratio` | `0.0` | Input/output长度范围比例 (浮动或 `{"input": i, "output": o}`) |
| `--random-mm-base-items-per-request` | `1` | 每个请求的多型项目基本数量 |
| `--random-mm-num-mm-items-range-ratio` | `0.0` | 每个要求的mm项目数量范围比 (在 [0, 1]) |
| `--random-mm-limit-mm-per-prompt` | `{"image": 255, "video": 1}` | 按modality项限额 |
| `--random-mm-bucket-config` | `{(256,256,1): 0.5, (720,1280,1): 0.5}` | 桶配置 |
| `--seed` | `0` | 数据集生成的种子 |
| `--request-id-prefix` | `mm-proc-` | 每次请求时间密钥的请求标识前置 |
| `--max-concurrency` | `1` | 最多的同时请求 (1个匹配Python的连续驱动器) |
| `--trust-remote-code` | `false` | 托运令牌和管理引擎的远程代码 |
| `--chat-template` | — | 聊天模板覆盖 (直线文本或路径) |

管理的无头发动机选项 (例如`--python`,`--data-parallel-address` ,`--data-parallel-rpc-port`,`--data-parallel-size`,`--max-model-len`,`--python-args`) 与其他管理的发动机命令共享;参见`vllm-bench mm-processor --help`.

</details>

## 标记器支持

标记器载有三层次的反弹链:

1. **本地拥抱面**  `tokenizer.json`从本地路径或枢纽 (最快)
2. **Tiktoken** `.tiktoken` / `.model`格式为Kimi,Qwen等 (自动从Python来源提取`pat_str`)
3. **服务器侧** 回到vLLM的`/tokenize`+`/detokenize`终端点

对于`random`数据集,即时代币长度在首次运行时被对服务器进行验证,并被缓存;随后的运行采用相同的模型+服务器跳转验证.当设置`--prompt-token-ids`时也会跳过验证 (代币数量是按构造准确的).

没有`tokenizer.json`的模型 (例如`nvidia/Kimi-K2.5-NVFP4`) 自动恢复到服务器端代码化;您也可以将`--tokenizer`指向运送`tokenizer.json`模型.

## 输出格式

JSON输出与`vllm bench serve` Python方案兼容.结果文件名为:

```text
{label}-{rate}qps-concurrency{max_concurrency}-{model}-{timestamp}.json
```

`{rate}`是Python (`10.0qps`,`infqps`) 的样子写的,而`{model}`是在`--model`没有给出的时是服务器的第一个模型.

在 `date` 领域中,使用相同的本地 `{timestamp}` (`%Y%m%d-%H%M%S`) 与 Python.

使用`--append-result`将多个运行添加到JSONL格式的相同文件中.`latencies`和`queue_times`总是包含;`--save-detailed`每次请求添加其他阵列 (input/output长度,ITL,生成文本,错误).

扫描和`--num-runs`每一个点或运行保存一个结果. 有明确的`--result-filename`,每个文件都得到一个`-<point>`后 (`out-concurrency8.json` ,`out-run2.json`); 在`--append-result`下,所有点都进入同一文件.

## 建筑

<details>
<summary><b>Source layout</b></summary>

```text
src/
├── main.rs                  # Entry point, mimalloc, tokio runtime, mode/subcommand dispatch
├── cli.rs                   # clap CLI argument definitions
├── config.rs                # Validated config, goodput/ramp-up parsing
├── benchmark.rs             # Core orchestrator (schedule, spawn, collect, verify, profile)
├── mm_processor.rs          # Offline mm preprocessing benchmark (mm-processor subcommand)
├── multi_turn.rs            # Multi-turn conversation orchestrator (channel workers)
├── compare.rs               # Result diff (--compare file_a.json file_b.json)
├── sweep.rs                 # Parameter sweep (--sweep-max-concurrency, --sweep-request-rate)
├── multi_run.rs             # Multi-run statistics (--num-runs N)
├── rate_control.rs          # Gamma/Poisson scheduling + linear/exponential ramp-up
├── ready_checker.rs         # Endpoint readiness with retry
├── tokenizer.rs             # Tokenizer abstraction (HF, tiktoken, server)
├── tiktoken.rs              # Tiktoken BPE loader with pat_str extraction
├── error.rs                 # Error types
├── backends/
│   ├── mod.rs               # Backend enum dispatch, typed SSE structs
│   ├── streaming.rs         # SSE stream parser with speculative JSON parse
│   ├── openai_completions.rs # /v1/completions backend
│   ├── openai_chat.rs       # /v1/chat/completions backend
│   ├── openai_responses.rs  # /v1/responses backend
│   └── pooling.rs           # Embedding/pooling/rerank backends (non-streaming)
├── datasets/
│   ├── mod.rs               # SampleRequest, ConversationTurn, MultiTurnConversation types
│   ├── random.rs            # Random dataset with rayon parallelism
│   ├── random_mm.rs         # Random multimodal dataset (JPEG generation, bucket sampling)
│   ├── multi_turn.rs        # Multi-turn synthetic + ShareGPT conversation generators
│   ├── sharegpt.rs          # ShareGPT JSON dataset loader
│   ├── speed_bench.rs       # NVIDIA SPEED-Bench loader (auto-download + cache)
│   └── hf_dataset.rs        # Generic HuggingFace dataset (auto-download, column detection)
├── metrics/
│   ├── mod.rs               # BenchmarkMetrics, MultiTurnMetrics structs
│   ├── calculator.rs        # Percentile/throughput/goodput/peak/multi-turn computation
│   └── steady_state.rs      # Steady-state window detection + plateau metrics
└── output/
    ├── mod.rs
    ├── console.rs           # Terminal output (matches Python format)
    └── json.rs              # JSON result serialization (Python-compatible schema)
```

</details>

### 主要设计决策

- **reqwest + tokio**  HTTP 客户端与连接集成,强迫HTTP/1.1,TCP_NODELAY与Python的aiohttp相匹配,避免在TTFT上纳格拉延迟通胀
- **mimalloc**  全球分配器,以减少高同步度的争端 (1400多项任务);页面无知,运行在arch64 4K和64K页面内核
- **`Arc<str>`提示** 零拷贝提示共享在托基奥任务中,消除8k代币提示的100k请求时最大内存3GB
- **每次请求** 每次请求的`tokio::spawn`,同时控制`Semaphore` (匹配Python的异步模式)
- **rayon** 跨CPU核心并行数据集生成 (200500x比Python更快于100k+提示)
- **Enum dispatch** 反向变体而不是特征对象 (避免异步特征对对象限制)
- **类型的SSE消化**  `CompletionChunk`/`ChatChunk` strucks skip未使用的JSON字段 (比`serde_json::Value`便宜)
- **可预测的JSON解析** SSE处理器使用`serde_json::value::RawValue`在`\n\n`到来之前检测完整的JSON,在TCP段被分开时提高TTFT/ITL的准确性
- **测量请求语义** 每个工作负载请求一次尝试,与Python相匹配;连接故障报告,而不是再尝试
- **托肯化器验证缓存** 服务器侧代币长度验证按模型+服务器对进行缓存

### 与Python的行为平衡

防腐的实现与Python `vllm bench serve`相匹配:

- SSE流媒体协议处理 (包括分断TCP段的投机分析)
- 时间语义 (单调 `Instant`与 Python的 `time.perf_counter()`相匹配)
- 聊天与完成的差异 (`max_completion_tokens`与`max_tokens`,内容类型,时间标签放置)
- JSON输出方案 (所有字段,键命名,`request_rate`作为字符串`"inf"`)
- 速度控制 (Gamma分布,正常化,爆率,linear/exponential升级)
- 计量 (TTFT/TPOT/ITL/E2EL百分比,峰值 tokens/sec,峰值同步性,良性)
- 采样参数通过`extra_body`融入请求体 (相同的优先规则)
- HF数据集即时构建 (完全GSM8k/MT-Bench分区的代币相同输入总数与Python相比;只针对数据集的Python聊天模板是故意不应用的 提示是原始发送的)
- CLI标志:Python的超级集,由`tests/cli_parity.rs`强制对抗一个
  快照Python解析器 (`tests/python_serve_flags.txt`,由
  在 repo 根中使用 `tests/benchmarks/test_rust_bench_cli_parity.py`)
  仅为Python剩余的明确允许列表 所以`VLLM_USE_RUST_BENCH=1`
  代表团不能默默拒绝记录的旗

## 环境变量

| 变量 | 描述 |
| ---------- | ------------- |
| `OPENAI_API_KEY` | 认证终端端的API密钥 (缓存,不按请求读取) |
| `HF_TOKEN` | 对于gated/private代币和数据集的HuggingFace代币 (回归`hf auth login`令牌文件) |
| `HF_HOME` | 取消用于代币化器和数据集分片的HuggingFace缓存位置 (默认`~/.cache/huggingface`) |
| `TOKIO_WORKER_THREADS` | 覆盖托基工人线程数量 (默认:物理核心) |

## 许可证

亚帕奇-2.0
</content>
</invoke>
