[English](README.md)

# 举例

采用vLLM的例子分为以下类别:

- **[`basic/`](../../examples/basic)** 线下推断和在线服务的最小例子.
- **[`generate/`](../../examples/generate)** 文本生成示例,包括多模式模型.
- **[`pooling/`](../../examples/pooling)**  嵌入,分类,得分,奖励等的例子
- **[`speech_to_text/`](../../examples/speech_to_text)** 语音转录,翻译和实时音频示例.
- **[`features/`](../../examples/features)**  单个vLLM功能的示范:自动预写缓存,投机解码,LoRA,结构化输出,快速嵌入,pause/resume,批量不变,KV事件,数据平行性等.
- **[`reasoning/`](../../examples/reasoning)** 与vLLM的推理例子.
- **[`tool_calling/`](../../examples/tool_calling)**  采用vLLM的function/tool通话的例子.
- **[`applications/`](../../examples/applications)** 应用例,如简单的API服务器,聊天机器人和RAG (恢复增强生成).
- **[`rl/`](../../examples/rl)** 强化学习的例子.
- **[`deployment/`](../../examples/deployment)**  在生产中部署vLLM的例子.
- **[`ray_serving/`](../../examples/ray_serving)** 使用Ray可扩展的服务.
- **[`disaggregated/`](../../examples/disaggregated)** 包括各种 kv缓存连接器 (LMCache, Mooncake, FlexKV, P2P NCCL) 和故障恢复的细分 P/D (Prefill/Decoding) 推断的例子.
- **[`scale_out/`](../../examples/scale_out)** 标记在 <>标记出API服务器的例子.
- **[`observability/`](../../examples/observability)** 计量,记录,追踪 (OpenTelemetry) 和仪表板 (Grafana,Perses).
