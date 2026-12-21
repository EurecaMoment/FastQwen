[English](README.md)

# 定制物件处理器

该目录包含了如何使用自定义logits处理器的示例, vLLM的离线推理API. Logits处理器允许您在采样之前修改模型的输出分布,从而实现了控制生成行为,如代币掩盖,限制解码和自定义采样策略.

## 脚本

### `dry.py` 干燥重复处罚

执行从llama.cpp移植的DRY (Don't Repeat Yourself) 重复惩罚,作为`DryState`,一个定制的日志处理器.请求通过`SamplingParams.extra_args`启动它,例如`{"dry_multiplier": 0.8}`.该示例在一批中两次发送一个提示,一次没有DRY,一次使用它,并打印出两个输出.`tests/v1/sample/test_dry.py`从这个文件中导入处理器.

```bash
python examples/features/logits_processor/dry.py
```

## 关键概念

- **批量级处理**:vLLM以批量级为高效的目的处理登录;查看[定制登录处理器指南](../../../docs/features/custom_logitsprocs.md)]界面.
- **`SamplingParams.extra_args`**:使用此以按要求向您的登录处理器传输自定义关键字参数 (例如,`target_token`).

## 进一步阅读

- [vLLM 样本采集参数](https://docs.vllm.ai/en/latest/api/inference_params.html#sampling-parameters)
- [vLLM LLM API](https://docs.vllm.ai/en/latest/api/offline_inference/llm.html)
