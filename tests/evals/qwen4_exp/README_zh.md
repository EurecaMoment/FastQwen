[English](README.md)

# Qwen4Exp精度评估

这个套件启动了Qwen3.8-Flash-Next-FP8 OpenAI兼容的服务器
使用EvalScope来评估GSM8K和AIME25.

```bash
# B200
pytest -s -v tests/evals/qwen4_exp/test_accuracy.py \
  --config-list-file=configs/models-b200.txt

# H200
pytest -s -v tests/evals/qwen4_exp/test_accuracy.py \
  --config-list-file=configs/models-h200.txt
```
