[English](README.md)

# 电压机

[LLM Compressor](https://docs.vllm.ai/projects/llm-compressor/en/latest/)是一个为vLLM部署优化模型的库.
它提供了一套全面的量化算法,包括支持FP4,FP8,INT8和INT4等量化技术.

## 为什么要使用LLM压缩机?

现代LLM通常包含数十亿个参数,存储在16位或32位浮点,需要大量的GPU内存,并限制部署选项.
量化降低了存储需求,同时通过将模型权重和激活的精度降低到较小的数据类型,保持了推理输出质量.

具有以下优势:

- **减少内存足迹**:在较小的GPU上运行较大的模型.
- **较低的推理成本**:为每个GPU提供更多的同时用户,直接降低生产部署的查询成本.
- **更快的推断**:较小的数据类型意味着消耗的内存带宽较小,这通常转化为更高的吞吐量,特别是对于内存绑定的工作负载.

LLM压缩机处理了量化,校准和格式转换的复杂性,并生产了与vLLM即时使用的模型.

## 主要特征

- **多个量化算法**:支持AWQ,GPTQ,AutoRound和Round-to-Nearest.
它还支持QuIP和SpinQuant式转换以及KV缓存和注意量化.
- **多种量化方法**:支持FP8,INT8,INT4,NVFP4,MXFP4,MxFP6,以及混合精度量化
- **一击量化**:以最小的校准数据快速量化模型
- **vLLM 集成**:使用压缩缩器格式无部署与vLLM的量化模型
- **Hugging Face兼容性**:与Hugging Face枢纽的模型一起工作

## 资源

- [LLM压缩机示例](https://github.com/vllm-project/llm-compressor/tree/main/examples)
- [GitHub存储库](https://github.com/vllm-project/llm-compressor)
