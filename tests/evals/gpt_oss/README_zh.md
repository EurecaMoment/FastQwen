[English](README.md)

# 使用GPT-OSS进行GPQA评估

本目录包含使用GPT-OSS评估包和vLLM服务器的GPQA评估测试.

## 使用

### 使用 pytest (如 buildkite) 进行测试

```bash
# H200
pytest -s -v tests/evals/gpt_oss/test_gpqa_correctness.py \
    --config-list-file=configs/models-h200.txt

# B200
pytest -s -v tests/evals/gpt_oss/test_gpqa_correctness.py \
    --config-list-file=configs/models-b200.txt
```

## 配置格式

在 `configs/`目录中的模型配置使用以下YAML格式:

```yaml
model_name: "openai/gpt-oss-20b"
metric_threshold: 0.568          # Minimum expected accuracy
reasoning_effort: "low"          # Reasoning effort level (default: "low")
server_args: "--tensor-parallel-size 2"  # Server arguments
startup_max_wait_seconds: 1800   # Max wait for server startup (default: 1800)
env:                             # Environment variables (optional)
  SOME_VAR: "value"
```

在 `server_args` 字段中,可以通过到 `vllm serve` 的任何参数.

在 `env` 字段中,接受环境变量词典,为服务器进程设置.

## 添加新模型

1. 在`configs/`目录中创建一个新的YAML配置文件
2. 将文件名添加到适当的`models-*.txt`文件中

## Tiktoken 编码文件

在第一次运行时,vLLM服务器需要自动从OpenAI的公布存储器中下载的TikToken编码文件:

- `cl100k_base.tiktoken`
- `o200k_base.tiktoken`

文件存储在`data/`目录中.在执行评估时,`TIKTOKEN_ENCODINGS_BASE`环境变量自动设置为指向该目录.
