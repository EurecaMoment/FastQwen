[English](README.md)

# 自动调节vLLM服务器参数

这种脚本自动化了寻找最佳服务器参数组合 (`max-num-seqs`和`max-num-batched-tokens`) 的过程,以最大限度地提高vLLM服务器的吞吐量.它还支持E2E延迟和先缓存击率等额外的限制.

## 内容表

- [条件](#prerequisites)
- [配置](#configuration)
- [如何运行](#how-to-run)]
- [使用例](#example-use-cases)
- [输出](#output)
- [它如何工作](#how-it-works)]

## 预先条件

在运行脚本之前,请确保完成以下步骤:

1. ** 克隆vLLM & 设置分支**: 克隆 vLLM 存储库,然后查看您想要的分支.

```bash
git clone https://github.com/vllm-project/vllm.git
cd vllm
# git checkout <your-branch>
```

1. **安装环境**:安装或更新正确的运行环境.为了使用TPU,激活`conda`环境并安装相应的`torch`和`torch_xla`版本.

2. **模型配置**:如果您使用定制模型,请确保其配置文件正确放置和可访问.

## 配置

在执行之前,必须设置下列变量在脚本顶部.

   注意:在运行脚本时,您也可以通过环境变量更改以下默认值.

```bash
MODEL=meta-llama/Llama-3.3-70B-Instruct SYSTEM=TPU TP=8 DOWNLOAD_DIR='' INPUT_LEN=128 OUTPUT_LEN=2048 MAX_MODEL_LEN=2300 MIN_CACHE_HIT_PCT=0 MAX_LATENCY_ALLOWED_MS=100000000000 NUM_SEQS_LIST="128 256" NUM_BATCHED_TOKENS_LIST="1024 2048 4096" VLLM_LOGGING_LEVEL=DEBUG bash auto_tune.sh
```

| 变量 | 描述 | 示例值 |
| --- | --- | --- |
| `BASE` | **需要.** 进入vLLM存储库目录的母目录的绝对路径. | `"$HOME"` |
| `MODEL` | **需要.**Vllm应提供Hugging Face型号标识符. | `"meta-llama/Llama-3.1-8B-Instruct"` |
| `SYSTEM` | **需要.**您运行的硬件. 选择:`TPU`或`GPU`. (对于其他系统,它可能不支持保存个人资料) | `"TPU"` |
| `TP` | 需要** 子平行性尺寸. | `1` |
| `DOWNLOAD_DIR` | **需要.**下载和加载模型权重的目录. | `""` (默认下载路径) |
| `INPUT_LEN` | **需要.** 要求输入长度. | `4000` |
| `OUTPUT_LEN` | 要求输出长度. | `16` |
| `MAX_MODEL_LEN` | ** 要求.* * 最大模型长度. | `4096` |
| `MIN_CACHE_HIT_PCT` | 设置为`0`来禁用. | `60` |
| `MAX_LATENCY_ALLOWED_MS` | 最多允许P99端到端延迟在毫秒.设置为非常大的数量 (例如,`100000000000`) 有效忽略延迟约束. | `500` |
| `NUM_SEQS_LIST` | 测试的`max-num-seqs`值的空间分离字符串. | `"128 256"` |
| `NUM_BATCHED_TOKENS_LIST` | 测试的`max-num-batched-tokens`值的空间分离字符串. | `"1024 2048 4096"` |
| `GPU_MEMORY_UTILIZATION` | 选择性.一个固定的`gpu-memory-utilization`,它会跳过下面的搜索. 除非GPU共享,否则将其不设置在GPU上;参见 [GPU内存使用](../../docs/configuration/optimization.md#gpu-memory-utilization). | `""` |

** 注:默认`NUM_SEQS_LIST`和`NUM_BATCHED_TOKENS_LIST`设置为中型inputs/outputs..对于非常短的环境 (例如,20个输入,20个输出代币),您可能需要测试更大的`max-num-seqs`值.

## 如何跑步

1. **配置**:编辑脚本并设置在 [Configuration](#configuration)节中的变量.
2. **执行**:运行脚本.由于这个过程可能需要很长的时间,因此强烈建议使用像`tmux`或`screen`这样的终端复合器,以防止脚本停止,如果连接丢失.

```bash
cd <FOLDER_OF_THIS_SCRIPT>
bash auto_tune.sh
```

    Please note that the `bash auto_tune.sh` command cannot contain full or partial path with keyword `vllm`, otherwise `pkill -f vllm` command will also kill this script itself.

## 使用例案例

以下是如何为不同的目标配置脚本的一些例子:

### 1.最大化吞吐量 (没有延迟限制)

- **目标**:找到最好的`max-num-seqs`和`max-num-batched-tokens`,以获得1800个输入代币和20个输出代币的最大可行的吞吐量.
- **配置**:

```bash
INPUT_LEN=1800
OUTPUT_LEN=20
MAX_MODEL_LEN=2048
MIN_CACHE_HIT_PCT=0
MAX_LATENCY_ALLOWED_MS=100000000000 # A very large number
```

### 2. 通过延迟要求最大化吞吐量

- **目标**:在P99端到端延迟必须低于500ms时,找到最好的服务器参数.
- **配置**:

```bash
INPUT_LEN=1800
OUTPUT_LEN=20
MAX_MODEL_LEN=2048
MIN_CACHE_HIT_PCT=0
MAX_LATENCY_ALLOWED_MS=500
```

### 3. 通过预写缓存和延迟要求最大化吞吐量

- **目标**: 设定60%的预先缓存击中率和500ms的延迟要求来找到最佳服务器参数.
- **配置**:

```bash
INPUT_LEN=1800
OUTPUT_LEN=20
MAX_MODEL_LEN=2048
MIN_CACHE_HIT_PCT=60
MAX_LATENCY_ALLOWED_MS=500
```

## 产量

在脚本完成后,您将发现结果在 `$BASE/auto-benchmark/` 中创建的新,时间标签目录中.

- **日志文件**:目录 (`$BASE/auto-benchmark/YYYY_MM_DD_HH_MM/`) 包含每个运行的详细日志:
    - `vllm_log_...txt`:每个参数组合的vLLM服务器的日志输出.
    - 查看`bm_log_...txt`:每个基准运行的`vllm bench serve`命令的日志输出.

- **最终结果总结**:日志目录中创建了一个名为`result.txt`的文件.它包含了每个测试组合的总结,并以总体最佳参数结尾.

```text
# Example result.txt content
hash:a1b2c3d4...
max_num_seqs: 128, max_num_batched_tokens: 2048, request_rate: 10.0, e2el: 450.5, throughput: 9.8, goodput: 9.8
max_num_seqs: 128, max_num_batched_tokens: 4096 does not meet latency requirement 500
...
best_max_num_seqs: 256, best_num_batched_tokens: 2048, best_throughput: 12.5, profile saved in: /home/user/vllm/auto-benchmark/2024_08_01_10_30/profile
```

  如果无法找到最佳参数,最后一行将是`best_max_num_seqs: 0, best_num_batched_tokens: 0, best_throughput: 0`. 这可能是由于服务器不正常启动,或者延迟要求过于严格.

- **Profiler Trace**:日志目录内部创建了一个名为`profile`的目录.它包含单个最好的运行中的个人资料追踪文件 (例如,TPU的`.xplane.pb`或GPU的`.json`追踪).

## 它是如何工作的

脚本遵循一个系统的过程来找到最佳的参数:

1. **找到Max GPU内存使用** (仅`SYSTEM=TPU`):脚本首先确定了最高安全的`gpu-memory-utilization` (从0.98开始下降),在启动服务器时不会导致Out-Of-Memory (OOM) 错误.这确保基准运行使用最大可用的内存,而不会崩. 在`SYSTEM=GPU`,或者当`GPU_MEMORY_UTILIZATION`设置时,它会跳过这个步骤:在CUDA和ROCm上,vLLM在加热后将KV缓存从内存中删除,并默认地将`gpu-memory-utilization`为1.0.

2. **Iterate和Benchmark**:然后进入嵌套循环,通过配置列表中提供的`max-num-seqs`和`max-num-batched-tokens`的每个组合进行反复.

3. **延迟知情通量搜索**:对于每个参数组合:
    - 发动了vLLM服务器.
    - 一个基准值首先运行以无限请求率 (`--request-rate inf`).
    - 如果产生的P99 E2E延迟在`MAX_LATENCY_ALLOWED_MS`限制范围内,则该吞吐量将被视为该配置的最大.
    - 如果延迟太高,脚本会通过不断降低请求率来进行搜索,直到延迟限制达到. 这为给定的参数和延迟要求找到最高的可持续吞吐量.

4. **追踪最佳结果**:在整个过程中,脚本追踪迄今为止最高有效吞吐量产生的参数组合.

5. **Profile Collection**:为了实现最好的运行,脚本保存了vLLM配置文件输出,可用TensorBoard等工具进行深度分析.

## 批发的`auto_tune`

`batch_auto_tune.sh`脚本允许您从单个配置文件中顺序运行多个`auto_tune.sh`实验.它通过参数集合列表进行代,每个参数执行`auto_tune.sh`,并将结果记录在输入文件中.

### 预先条件

- **jq**: 这个脚本需要`jq`来解析JSON配置文件.
- **gcloud**:如果您计划将结果上传到Google云存储器,则必须安装并验证`gcloud` CLI.

### 如何跑步

1. ** 创建一个JSON配置文件**:创建一个包含一个JSON对象阵列的文件 (例如,`runs_config.json`).每个对象定义了单个`auto_tune.sh`运行的参数.

2. **执行脚本**:

    ```bash
    bash batch_auto_tune.sh <path_to_json_file> [gcs_upload_path]
    ```

    - `<path_to_json_file>`: ** 要求.** 路径到您的JSON配置文件.
    - `[gcs_upload_path]`: **可选.** 一个GCS路径 (例如,`gs://my-bucket/benchmark-results`) 将每个运行的详细结果和个人资料上传.如果空,结果将在本地文件系统上可用 (参见`RESULT_FILE=/path/to/results/file.txt`日志).

### 配置文件

JSON 配置文件应该包含一个对象阵列.每个对象的键与`auto_tune.sh`的配置变量相符 (参见](#configuration)以上的配置表).这些键将用于每个运行中转换为大写环境变量.

以下是`runs_config.json`的两个基准配置:

```json
[
  {
    "base": "/home/user",
    "model": "meta-llama/Llama-3.1-8B-Instruct",
    "system": "TPU", # OR GPU
    "tp": 8,
    "input_len": 128,
    "output_len": 2048,
    "max_model_len": 2300,
    "num_seqs_list": "128 256",
    "num_batched_tokens_list": "8192 16384"
  },
  {
    "base": "/home/user",
    "model": "meta-llama/Llama-3.1-70B-Instruct",
    "system": "TPU", # OR GPU
    "tp": 8,
    "input_len": 4000,
    "output_len": 16,
    "max_model_len": 4096,
    "num_seqs_list": "64 128",
    "num_batched_tokens_list": "4096 8192",
    "max_latency_allowed_ms": 500
  }
]
```

### 产量

该脚本修改了已有的输入JSON文件,将每个运行的结果添加到相应的对象中.

- `run_id`:来自时间的运行唯一标识符.
- `status`:运行结果 (`SUCCESS`, `FAILURE`或 `WARNING_NO_RESULT_FILE`).
- `results`:从`auto_tune.sh`运行中的`result.txt`文件的内容.
- `gcs_results`:运行文物存储的GCSURL (如果提供了GCS路径).

在完成后,将成功和失败的运行总结打印到控制台上.
