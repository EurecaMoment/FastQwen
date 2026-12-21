[English](README.md)

# GSM8K精度评估

本目录包含了以以 GSM8K 标识为替代的 lm-eval-harness 评估,使用一个孤立的 GSM8K脚本和vLLM 服务器来提高性能和控制.

## 使用

### 使用 pytest (如 buildkite) 进行测试

```bash
pytest -s -v tests/evals/gsm8k/test_gsm8k_correctness.py \
    --config-list-file=configs/models-small.yaml
```

### 运行独立的评估脚本

```bash
# Start vLLM server first
vllm serve Qwen/Qwen2.5-1.5B-Instruct --port 8000

# Run evaluation
python tests/evals/gsm8k/gsm8k_eval.py --port 8000
```

对于只使用聊天的模型,通过`/v1/chat/completions`发送提示:

```bash
python tests/evals/gsm8k/gsm8k_eval.py --port 8000 \
    --use-chat-completions --max-tokens 1024 \
    --chat-template-kwargs '{"enable_thinking": false}'
```

服务器应用聊天模板,使用其服务模型,所以`--model`是
在聊天模式下,`temperature`只会发送当给 `--temperature`,
因此,服务器的默认样本采样是否适用的;完成模式保持了
聊天模式不会发送停止字符串;完成模式保留它们.
`--reasoning-effort`, `--top-p`和 `--top-k`设置匹配请求字段
只有最后的答案得到了`content`.
在 `--save-results` 中记录使用的请求设置.

## 配置格式

在 `configs/`目录中的模型配置使用以下YAML格式:

```yaml
model_name: "Qwen/Qwen2.5-1.5B-Instruct"
accuracy_threshold: 0.54  # Minimum expected accuracy
num_questions: 1319       # Number of questions (default: full test set)
num_fewshot: 5            # Few-shot examples from train set
server_args: "--max-model-len 4096 --tensor-parallel-size 2 --moe-backend flashinfer_cutlass"  # Server arguments
env:                      # Environment variables (optional)
  VLLM_LOGGING_LEVEL: "DEBUG"
```

在 `server_args` 字段中,可以通过到 `vllm serve` 的任何参数.

在 `env` 字段中,接受环境变量词典,为服务器进程设置.
