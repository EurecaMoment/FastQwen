[English](README.md)

# MRCR长文本准确度评估

长文本行为烟雾测试使用 OpenAI 公共的 `openai/mrcr`  ](https://huggingface.co/datasets/openai/mrcr) 模型看到一个长时间的聊天,与几个近似重复的"针头"并且必须复制一个特定的早期助理转动字面上,用一个随机的反猜测字符串预先.

**得分:**如果答案不以`random_string_to_prepend`开始,则得分为0;否则取消了前,报告了对参考答案的平均`SequenceMatcher.ratio()`.

## 使用

```bash
# Pytest (spawns the server)
pytest -s -v tests/evals/mrcr/test_mrcr_correctness.py \
    --config-list-file=configs/models-small.txt

# Standalone (server already running; model and context auto-discovered)
vllm serve Qwen/Qwen3-0.6B --reasoning-parser qwen3 --port 8000
python tests/evals/mrcr/mrcr_eval.py --port 8000
```

## 配置

```yaml
model_name: "Qwen/Qwen3-0.6B"
# Per-needle thresholds catch bucket-specific regressions (sliding window,
# chunked prefill, prefix cache) that an aggregate can hide. A scalar
# (e.g. `match_ratio_threshold: 0.20`) is also accepted and checked against
# the mean match ratio.
match_ratio_threshold:
  2: 0.30
  4: 0.15
  8: 0.10
num_samples: 30
needles: [2, 4, 8]
# max_prompt_tokens: 32768       # Optional; defaults to server max_model_len - max_tokens - 256
max_tokens: 2048
concurrency: 8
server_args: "--max-model-len 32768 --reasoning-parser qwen3"
```

## 备忘录

- 样本从三块公园 (`{N}needle/{N}needle_0.parquet`) 流;只有第一批排队被取回,而不是完整的1.4GB备用.
- `max_prompt_tokens`默认为 `max_model_len - max_tokens - 256`,即填写服务器广告的任何文本.设置 `--max-model-len` 在服务器上控制烟雾测试文本长度;在客户端上取代 `--max-prompt-tokens` 以限制在以下.
- 样本长度由`n_chars × 4 ≤ max_prompt_tokens`预先过,然后通过服务器的`/tokenize`端点在实际聊天模板下验证.
- 推理模型:使用`--reasoning-parser <name>`启动服务器 (例如`qwen3`,`deepseek_r1`),以便`<think>`进入`message.reasoning_content`并不会污染得分的答案.
