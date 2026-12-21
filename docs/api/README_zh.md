[English](README.md)

# 总结

## 配置

对于vLLM的配置类的API文档.

- [vllm.config.ModelConfig][]
- [vllm.config.CacheConfig][]
- [vllm.config.LoadConfig][]
- [vllm.config.ParallelConfig][]
- [vllm.config.SchedulerConfig][]
- [vllm.config.DeviceConfig][]
- [vllm.config.SpeculativeConfig][]
- [vllm.config.LoRAConfig][]
- [vllm.config.MultiModalConfig][]
- [vllm.config.PoolerConfig][]
- [vllm.config.StructuredOutputsConfig][]
- [vllm.config.ProfilerConfig][]
- [vllm.config.ObservabilityConfig][]
- [vllm.config.KVTransferConfig][]
- [vllm.config.CompilationConfig][]
- [vllm.config.VllmConfig][]

## 线下推理

士课程.

- [vllm.LLM][]

快速方案用于 LLM API.

- [vllm.inputs.llm][]

## 发动机vLLM

在线和线上推断的引擎类.

- [vllm.LLMEngine][]
- [vllm.AsyncLLMEngine][]

## 偏差参数

对于vLLMAPI的偏差参数.

- [vllm. SamplingParams][]
- [vllm.PoolingParams][]

## 多种方式

通过[vllm.multimodal][]包,vLLM为多模式模型提供实验支持.

多模式输入可以与文本和代币提示一起传输到 [支持型号](../models/supported_models.md#list-of-multimodal-language-models)
通过 [vllm.inputs.PromptType][中的`multi_modal_data`字段.

您是否想加入自己的多模式模型? 请遵循列出的指令 [这里](../contributing/model/multimodal.md).

- [vllm.multimodal.MULTIMODAL_REGISTRY][]

### 内部数据结构

- [vllm.multimodal.inputs.PlaceholderRange][]
- [vllm.multimodal.inputs.NestedTensors][]
- [vllm.multimodal.inputs.MultiModalFieldElem][]
- [vllm.multimodal.inputs.MultiModalFieldConfig][]
- [vllm.multimodal.inputs.MultiModalKwargsItem][]
- [vllm.multimodal.inputs.MultiModalKwargsItems][]

### 数据分析

- [vllm.multimodal.parse][]

### 数据处理

- [vllm.multimodal.processing][]

### 登记处

- [vllm.multimodal.registry][]

## 模型开发

- 现在我还在做什么? model_executor 模型. interfaces_base 其他地方
- [vllm.model_executor.models.interfaces][]
- [vllm.model_executor.models.adapters][]
