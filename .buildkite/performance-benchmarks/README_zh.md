[English](README.md)

# vLLM基准组件

## 介绍

该目录包含了一个比较测量套件,使**开发人员**可以在本地运行并获得关于其PR improves/degrades vllm的性能的清晰度.
vLLM 根据 [perf.vllm.ai]保持持续的绩效基准 ](https://perf.vllm.ai/)  提供 PyTorch 报警局.

## 绩效基准快速概述

**基准测量覆盖范围**:B200,A100,H100,Intel® Xeon®处理器,Intel ® Gaudi® 3加速器和不同型号的Arm® NeoverseTM服务的延迟,吞吐量和固定-qps.

**测量时间**:大约1小时.

**对于基准分析开发者**:请尽最大努力将基准分析的持续时间限制在约1小时内,以免持续时间.

## 引发基准

需要手动启动基准:

```bash
bash .buildkite/performance-benchmarks/scripts/run-performance-benchmarks.sh
```

运行时间环境变量:

- `ON_CPU` : 在英特尔 Xeon®和Arm® NeoverseTM处理器上设置值为1
- `SERVING_JSON`:用于服务测试的JSON文件.默认值是空串 (使用默认文件).
- `LATENCY_JSON`:用于延迟测试的JSON文件.默认值是空串 (使用默认文件).
- `THROUGHPUT_JSON`:用于整个测试的JSON文件.默认值是空串 (使用默认文件).
- `REMOTE_HOST`: 远程vLLM服务的 IP 进行基准.默认值是空串.
- `REMOTE_PORT`:远程vLLM服务的端口进行基准.默认值是空串.

## 绩效基准细节

详细描述见[performance-benchmarks-descriptions.md](performance-benchmarks-descriptions.md)],并使用`tests/latency-tests.json`,`tests/throughput-tests.json`和`tests/serving-tests.json`来配置试验案例.
> 注:对于Intel® Xeon®处理器,使用`tests/latency-tests-cpu.json`,`tests/throughput-tests-cpu.json`和`tests/serving-tests-cpu.json`.
> 在Intel® Gaudi® 3加速器中,使用`tests/latency-tests-hpu.json`,`tests/throughput-tests-hpu.json`和`tests/serving-tests-hpu.json`.
> 在 Arm® NeoverseTM 中,使用 `tests/latency-tests-arm64-cpu.json`, `tests/throughput-tests-arm64-cpu.json`和 `tests/serving-tests-arm64-cpu.json`.

### 延迟测试

以下是`latency-tests.json`内部的一项测试的例子:

```json
[
    {
        "test_name": "latency_llama8B_tp1",
        "parameters": {
            "model": "meta-llama/Meta-Llama-3-8B",
            "tensor_parallel_size": 1,
            "load_format": "dummy",
            "num_iters_warmup": 5,
            "num_iters": 15
        }
    },
]
```

在这个例子中:

- 其他 `test_name` 检测的特征是测试的独特标识符. `latency-tests.json` 首先要说 `latency_` 现在,我们要去.
- 其他 `parameters` 控制该命令行参数的属性 `vllm bench latency` 请注意,请使用"" `_` 没有把子放在桌子上 `-` 在指令行参数的指定时,以及 `run-performance-benchmarks.sh` 将突出字符转换为点击, `vllm bench latency` 例如,对应的命令行参数为 `vllm bench latency` 们会 `--model meta-llama/Meta-Llama-3-8B --tensor-parallel-size 1 --load-format dummy --num-iters-warmup 5 --num-iters 15`

请注意,性能数字对参数的值非常敏感. 请确保参数是正确的设置.

警告:基准测量脚本将自行保存json结果,所以请不要在json文件中配置`--output-json`参数.

### 吞吐量测试

测试在`throughput-tests.json`中指定.语法类似于`latency-tests.json`,但参数将被传输到`vllm bench throughput`.

这个测试的数量也稳定-- 这个数量的值稍微变化可能会使表现数量大大变化.

### 服务测试

我们通过使用`vllm bench serve`测试吞吐量,请求率=inf来覆盖在线服务总费.相应的参数在`serving-tests.json`中,以下是一个例子:

```json
[
    {
        "test_name": "serving_llama8B_tp1_sharegpt",
        "qps_list": [1, 4, 16, "inf"],
        "server_parameters": {
            "model": "meta-llama/Meta-Llama-3-8B",
            "tensor_parallel_size": 1,
            "disable_log_stats": "",
            "load_format": "dummy"
        },
        "client_parameters": {
            "model": "meta-llama/Meta-Llama-3-8B",
            "backend": "vllm",
            "dataset_name": "sharegpt",
            "dataset_path": "./ShareGPT_V3_unfiltered_cleaned_split.json",
            "num_prompts": 200
        }
    },
]
```

在这个例子中:

- 测试的`test_name`属性也是一个独特的标识符.它必须由`serving_`开始.
- `server-parameters` 包含为 vLLM服务器的命令行参数.
- `client-parameters`包括`vllm bench serve`的命令行参数.
- `qps_list`控制测试的qps列表.它将用于配置`--request-rate`参数在`vllm bench serve`中

与延迟和延迟基准 (由于`benchmark_serving.py`内部随机分类数据集采样) 相比,该测试的数量不那么稳定,但这个数量的大变化 (例如5%的变化) 仍然很大地改变了输出.

警告:基准测量脚本将自行保存json结果,因此请不要在`--save-results`中配置`serving-tests.json`或其他与结果节省相关参数.

#### 默认参数字段

我们可以用键`defaults`指定一个 JSON 字段中的默认参数.该字段中定义的参数适用于所有服务测试,并且可以在测试案例字段中被覆盖.以下是一个例子:

<details>
<summary> An Example of default parameters field </summary>

```json
{
  "defaults": {
    "qps_list": [
      "inf"
    ],
    "server_environment_variables": {
      "VLLM_ALLOW_LONG_MAX_MODEL_LEN": 1
    },
    "server_parameters": {
      "tensor_parallel_size": 1,
      "dtype": "bfloat16",
      "block_size": 128,
      "disable_log_stats": "",
      "load_format": "dummy"
    },
    "client_parameters": {
      "backend": "vllm",
      "dataset_name": "random",
      "random-input-len": 128,
      "random-output-len": 128,
      "num_prompts": 200,
      "ignore-eos": ""
    }
  },
  "tests": [
    {
      "test_name": "serving_llama3B_tp2_random_128_128",
      "server_parameters": {
        "model": "meta-llama/Llama-3.2-3B-Instruct",
        "tensor_parallel_size": 2,
      },
      "client_parameters": {
        "model": "meta-llama/Llama-3.2-3B-Instruct",
      }
    },
    {
      "test_name": "serving_qwen3_tp4_random_128_128",
      "server_parameters": {
        "model": "Qwen/Qwen3-14B",
        "tensor_parallel_size": 4,
      },
      "client_parameters": {
        "model": "Qwen/Qwen3-14B",
      }
    },
  ]
}
```

</details>

### 视觉化结果

`convert-results-json-to-markdown.py`可以帮助您将基准分析结果放入一个标记表中,通过将 [descriptions.md](performance-benchmarks-descriptions.md)格式化为真实基准分析的结果.
您可以在`buildkite/performance-benchmark`工作页面中找到表格中呈现的结果.
如果您看不到表格,请等到基准完成运行.
该表的json版本 (与基准指标的json版) 也将添加到标记文件中.
基准分析结果 (以json文件格式) 在基准分析的`Artifacts`表格中.

#### 绩效比较

按照 [性能结果比较](https://docs.vllm.ai/en/latest/benchmarking/dashboard/#performance-results-comparison)中的说明来分析性能结果和尺寸指南.
