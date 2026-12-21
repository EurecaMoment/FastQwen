[English](README.md)

# vLLM 信息化指南

命令行工具用于运行和管理vLLM模型.

```bash
vllm --help
```

可用命令:

```bash
vllm {chat,complete,serve,launch,bench,collect-env,download-kernels,run-batch,preload}
```

## 服务

启动vLLM OpenAI兼容API服务器.

开始一个模型:

```bash
vllm serve meta-llama/Llama-2-7b-hf
```

指定端口:

```bash
vllm serve meta-llama/Llama-2-7b-hf --port 8100
```

通过Unix域插座服务:

```bash
vllm serve meta-llama/Llama-2-7b-hf --uds /tmp/vllm.sock
```

查看更多选项:

```bash
# To list all flags
vllm serve --help=all

# To view an argument group
vllm serve --help=ModelConfig

# To view a single argument
vllm serve --help=max-num-seqs

# To search by keyword or flag name
vllm serve --help=max
```

"人类可读的整数参数"
    Many integer arguments accept human-readable suffixes for convenience. For example:

    - `1k` = 1000 (十分之一公斤)
    - `1K` 子 (子)
    - `1m` = 1,000,000 (十分数Mega)
    - `1M` 子,子, ?? 子,子
    - `1g` 现在, `1G` = 1 亿 / 1 吉比字
    - `1t` 现在, `1T` 值为1万亿/1天比特

    Decimal suffixes (`k`, `m`, `g`, `t`) also accept floating point: `25.6k` = 25,600.
    Binary suffixes (`K`, `M`, `G`, `T`) require integers: `32K` = 32,768.

    Supported arguments include: `--max-model-len`, `--max-num-batched-tokens`, `--max-num-scheduled-tokens`, `--kv-cache-memory-bytes`, `--safetensors-prefetch-block-size`.

查看[vllm serve](./serve.md)所有可用的论点的完整引用.

## 发射

启动单个vLLM组件.

```bash
# Launch the rendering server component
vllm launch render meta-llama/Llama-3.2-1B-Instruct

# Inspect all available flags for the render component
vllm launch render --help=all
```

查看[vllm发射染](./launch/render.md)对于当前发射
组件参考.

## 聊天

通过运行 API 服务器生成聊天完成.

```bash
# Directly connect to localhost API without arguments
vllm chat

# Specify API url
vllm chat --url http://{vllm-serve-host}:{vllm-serve-port}/v1

# Quick chat with a single prompt
vllm chat --quick "hi"

# Print TTFT and throughput statistics after each response
vllm chat --stats
```

查看[vllm chat](./chat.md)所有可用的论点.

## 完整

通过运行 API 服务器生成基于给出的提示的文本完成.

```bash
# Directly connect to localhost API without arguments
vllm complete

# Specify API url
vllm complete --url http://{vllm-serve-host}:{vllm-serve-port}/v1

# Quick complete with a single prompt
vllm complete --quick "The future of AI is"

# Print TTFT and throughput statistics after each response
vllm complete --stats
```

查看[vllm complete](./complete.md)所有可用的论点.

## 子

运行延迟在线服务吞吐量和离线推理吞吐量基准测试.

为了使用基准指令,请使用`pip install vllm[bench]`安装附加依赖.

可用命令:

```bash
vllm bench {forward, latency, serve, throughput}
```

### 前进

具体批量模型进行基准测量:每个案例列出其要求为 `[N*]Q[@K][c][:D]` 填写前标是预写缓存击 unless  `c` 标志着零碎的预填;它们仅在具有SWA限制的重播模型上不同,这些模型重新计算了最后一个击中窗口. `--kv-len-jitter` 根据每一个DP级别的相同情况,每一步 (前进和目标采样) 都被采集为一次性. CUDA 要求使用模型的默认样本参数从  `generation_config.json` ( `--generation-config` 现在 `--override-generation-config` ),或温度1.0 没有 top-p/top-k 如果没有设置,使用 `--exclude-sampler` 取消目标样本和拒绝样本的时间. 使用  `torchrun` 对于每个GPU一个过程 DP/TP/EP/PCP/PP.   CUDA 现在只能说. `--profile-dir DIR` 写一个Perfetto跟踪和每个核GPU时间总结的每个案例;  `python -m vllm.benchmarks.forward.profile A.kernels.json [B.kernels.json]` 根据Nsight系统, 总结或比较两个. `nsys profile --capture-range=cudaProfilerApi --capture-range-end=repeat --cuda-graph-trace=node` 记录这些重复,每案一个报告.

```bash
vllm bench forward \
    --model meta-llama/Llama-3.2-1B-Instruct \
    --case decode=32*1@4096 \
    --case mix=2048,32*1@4096
```

对于混合型attention/recurrent车型,验证保留了反复的
每次重播都会恢复这些
包含包装的KV布局.
这些快照消耗了额外的GPU内存,
测量前进间隔.

PCP使用`--prefill-context-parallel-size`,模型运行者支持
案例描述全球批次,每位PD,然后PCP分开;
`num_local_tokens` 现在 `num_tokens_after_padding` 其他 `batch_order` 在每个级别
JSON结果描述本地分区 (请求可以出现两次).
例如,四个GPU:

```bash
torchrun --nproc-per-node=4 -m vllm.entrypoints.cli.main bench forward \
    --model MODEL --tensor-parallel-size 2 --prefill-context-parallel-size 2 \
    --case prefill=8192 --case mix=2048,8*1@4096
```

在`--pipeline-parallel-size`中,基准流程是相同的微电池
通过采集的阶段.`median_us`测量每个微包从其第一个
阶段的前进开始到最后阶段的先进完成,包括PP
在其他微型洗手机正在飞行时,
这是在稳定状态负载下的延迟,而不是完成间隔.
每级JSON包括阶段时间线和估计的时钟同步
在微秒内的不确定性.

```bash
torchrun --nproc-per-node=4 -m vllm.entrypoints.cli.main bench forward \
    --model MODEL --pipeline-parallel-size 2 --tensor-parallel-size 2 \
    --case prefill8x1k=8*1024 --case prefill1x8k=8192
```

在`--speculative-config`中,时间包括目标前进,拒绝
验证行的样本采集,以及MTP,EAGLE,DSpark或DFlash的建议,
使用`--exclude-drafter`来放下
起草者假设所有起草令牌都被接受,
使用固定奖金代币,无论拒绝样本的结果如何.
路径使用CUDA图形,在每次重播之前恢复批量状态.
适用于合成MoE路由装置 (`--routing balanced`或`--routing zipf`)
在目标模型上,草稿人使用其模型路由,所以使用实际重量
在测量MoE草稿时.对于Ziff分布及其限制,
查看[模型前行指标](../benchmarking/cli.md#model-forward-benchmark).

```bash
vllm bench forward --model Qwen/Qwen3-1.7B \
    --speculative-config '{"model":"AngelSlim/Qwen3-1.7B_eagle3","method":"eagle3","num_speculative_tokens":3}' \
    --case verify=16*4@4096:3
```

查看[vllm法庭前](./bench/forward.md)所有可用的论点的完整参考.

### 延迟时间

测量单批请求的延迟.

```bash
vllm bench latency \
    --model meta-llama/Llama-3.2-1B-Instruct \
    --input-len 32 \
    --output-len 1 \
    --enforce-eager \
    --load-format dummy
```

查看[vllm bench latency](./bench/latency.md)所有可用的参数的完整引用.

### 服务

在线服务吞吐量.

```bash
vllm bench serve \
    --model meta-llama/Llama-3.2-1B-Instruct \
    --host server-host \
    --port server-port \
    --random-input-len 32 \
    --random-output-len 4  \
    --num-prompts  5
```

查看[vllm bench serve](./bench/serve.md)所有可用的论据的完整参考.

### 吞吐量

在线推理吞吐量进行基准测试.

```bash
vllm bench throughput \
    --model meta-llama/Llama-3.2-1B-Instruct \
    --input-len 32 \
    --output-len 1 \
    --enforce-eager \
    --load-format dummy
```

查看[vllm 基板吞吐量](./bench/throughput.md)所有可用的参数的完整引用.

## 收取资金

开始收集环境信息.

```bash
vllm collect-env
```

## 下载核

安装vLLM的依赖部门将下载的预编译核
在启动时编译. 在安装或升级vLLM后运行.
在 FlashInfer 没有安装时,它不会做任何事情.

```bash
vllm download-kernels

# Print the install commands without running them
vllm download-kernels --dry-run
```

查看[vllm download-kernels](./download-kernels.md)所有可用的参数的完整引用.

## 运行批量

运行批量提示,并将结果写入文件中.

运行一个本地文件:

```bash
vllm run-batch \
    -i examples/features/openai_batch/openai_example_batch.jsonl \
    -o results.jsonl \
    --model meta-llama/Meta-Llama-3-8B-Instruct
```

使用远程文件:

```bash
vllm run-batch \
    -i https://raw.githubusercontent.com/vllm-project/vllm/main/examples/features/openai_batch/openai_example_batch.jsonl \
    -o results.jsonl \
    --model meta-llama/Meta-Llama-3-8B-Instruct
```

对于批量嵌入,创建一个`embeddings.jsonl`文件,每行一个请求:

```json
{"custom_id":"embedding-1","method":"POST","url":"/v1/embeddings","body":{"model":"intfloat/multilingual-e5-small","input":"query: What is vLLM?","encoding_format":"float"}}
```

```bash
vllm run-batch -i embeddings.jsonl -o results.jsonl \
    --model intfloat/multilingual-e5-small
```

每个输出都保留了请求的`custom_id`.成功的嵌入式显示在
`response.body.data` 其他 `response.status_code` 设置为 `200` 其他 `error` 设置为
`null`. 检查每个输出状态和错误字段:完成的批量可以
包含失败的请求.

查看[vllm run-batch](./run-batch.md)所有可用的论点的完整参考.

## 预装

发射重量缓存妖魔 (每GPU一个) 保持后量化,
在GPU内存中的TP分量和服务CUDAIPC手柄到vLLM发动机
然后将引擎重新启动,
零副本的IPC,而不是从磁盘重新充电,使发动机快速重新启动.

```bash
# Launch one daemon per GPU
vllm preload --model meta-llama/Llama-3.2-1B-Instruct --tensor-parallel-size 4

# Engines then load from the daemons
vllm serve meta-llama/Llama-3.2-1B-Instruct --tensor-parallel-size 4 \
    --load-format ipc_cache
```

机器的标准引擎参数 (模型,dtype,量化,
子平行尺寸, ...) 加上`--weight-cache-socket-dir`来覆盖
包含每个GPU的Unix插座,以及`--weight-cache-master-port` /
`--weight-cache-draft-master-port` 为了定恶魔约会端口
多节点和投机解码设置.
在发射过程中拒绝了流程平行.

查看[Preload](../features/preload.md)的功能,缓存模式,以及
[vllm预装](./preload.md)为全部引用
现有的论点.

## 更多的帮助

对于任何子命令的详细选项,使用:

```bash
vllm <subcommand> --help
```
