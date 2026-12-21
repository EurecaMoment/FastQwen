[English](README.md)

# 基准指标

该目录曾包含了vLLM的基准脚本和用于性能测试和评估的工具.

## 内容

- **服务基准**:测试在线推断性能的脚本 (延迟,吞吐量)
- **通过输出基准**:测试离线批次推断性能的脚本
- **专业基准**:用于测试结构化输出,预写缓存,长文档QA,请求优先级和多模式推理等特定功能的工具
- **数据集工具**:从各种基准数据集 (ShareGPT, HuggingFace数据集,合成数据等) 中进行加载和采样的框架

## 使用

详细的使用说明,示例和数据集信息,请参见 [基准CLI文档](https://docs.vllm.ai/en/latest/benchmarking/cli/#benchmark-cli).

查看完整的CLI参考:

- <https://docs.vllm.ai/en/latest/cli/bench/latency.html>
- <https://docs.vllm.ai/en/latest/cli/bench/serve.html>
- <https://docs.vllm.ai/en/latest/cli/bench/throughput.html>
