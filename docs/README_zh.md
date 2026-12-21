---
隐藏:
  - 航行
  - 子
---

[English](README.md)


# 欢迎来到vLLM

<figure markdown="span">
  ![](./assets/logos/vllm-logo-text-light.png){ align="center" alt="vLLM Light" class="logo-light" width="60%" }
  ![](./assets/logos/vllm-logo-text-dark.png){ align="center" alt="vLLM Dark" class="logo-dark" width="60%" }
</figure>

<p style="text-align:center">
<strong>Easy, fast, and cheap LLM serving for everyone
</strong>
</p>

<p style="text-align:center">
<script async defer src="https://buttons.github.io/buttons.js"></script>
<a class="github-button" href="https://github.com/vllm-project/vllm" data-show-count="true" data-size="large" aria-label="Star">Star</a>
<a class="github-button" href="https://github.com/vllm-project/vllm/subscription" data-show-count="true" data-icon="octicon-eye" data-size="large" aria-label="Watch">Watch</a>
<a class="github-button" href="https://github.com/vllm-project/vllm/fork" data-show-count="true" data-icon="octicon-repo-forked" data-size="large" aria-label="Fork">Fork</a>
</p>

vLLM 是一个快速和易于使用的LLM推断和服务图书馆.

首先是在"天空计算实验室"开发的 ](https://sky.cs.berkeley.edu) 在伯克利大学, vLLM 已成长为由2000多名贡献者组成的数十个学术机构和公司的多元社区建立和维护的最活跃的开源人工智能项目之一.

哪里开始使用vLLM取决于用户类型.

- 在vLLM上运行开源模型,我们建议从 [快速启动指南](./getting_started/quickstart.md)]开始
- 使用vLLM构建应用程序,我们建议从[用户指南](./usage/README.md)]开始
- 建构vLLM,我们建议从[开发者指南](./contributing/README.md)]开始.

关于vLLM的发展的信息,请见:

- [路线图](https://roadmap.vllm.ai)
- [释放](https://github.com/vllm-project/vllm/releases)

vLLM具有快速的功能:

- 最先进的服务输出
- 通过 [**PagedAttention**](https://blog.vllm.ai/2023/06/20/vllm.html)有效管理注意键和值内存
- 接入请求的连续批量,零件预填,预写缓存
- 快速和灵活的模型执行,采用零件式和完整的CUDA/HIP图表
- 定量化:FP8,MXFP8/MXFP4,NVFP4,INT8,INT4,GPTQ/AWQ ,GGUF,压缩光器,ModelOpt,TorchAO和[more](https://docs.vllm.ai/en/latest/features/quantization/index.html)]
- 优化关注内核,包括FlashAttention,FlashInfer,TRTLLM-GEN,FlashMLA和Triton
- 用CUTLASS,TRTLLM-GEN,CuTeDSL来优化GEMM/MoE内核进行各种精度
- 含n-gram,后音,EAGLE,DFlash的投机解码
- 使用 torch.compile的自动内核生成和图表水平转换
- 分类式预填,解码和编码

vLLM具有灵活性和易于使用:

- 与受欢迎的Hugging Face模型无整合
- 高吞吐量服务,包括*平行采样*,*光束搜索*等各种解码算法
- 分布式推理的度,流程,数据,专家和文本平行性
- 流输出
- 使用xgrammar或指导的结构化输出生成
- 工具调用和推理仪器
- OpenAI兼容的API服务器,加上人类信息API和gRPC支持
- 密集层和MoE层的有效多LoRA支持
- 支持NVIDIAGPU,AMDGPU和x86/ARM/PowerPCCPU. 此外,包括谷歌TPU,英特尔高迪,IBM Spyre,华为升级,反叛NPU,果,MetaXGPU,IluvatarCoreX GPU等多种硬件插件.

在HuggingFace上,vLLM无支持200多个模型架构,包括:

- 只有解码器的LLM (例如,Llama,Qwen,Gemma)
- 专家合并法学 (例如Mixtral,DeepSeek-V3,Qwen-MoE,GPT-OSS)
- 混合注意力和状态空间模型 (例如,Mamba,Qwen3.5)
- 多模式型车型 (例如,LLaVA,Qwen-VL,Pixtral)
- 嵌入和检索模型 (例如,E5-Mistral,GTE,ColBERT)
- 奖励和分类模型 (例如,Qwen-数学)

支持型号的完整列表 [这里] ](./models/supported_models.md) 现在,我们要去.

查看以下信息:

- [vLLM宣布博客帖子](https://blog.vllm.ai/2023/06/20/vllm.html) (进入页面关注)
- [vLLM文件](https://arxiv.org/abs/2309.06180) (SOSP 2023)
- [连续批量如何使LLM推断的吞吐量达到23倍,同时降低p50延迟](https://www.anyscale.com/blog/continuous-batching-llm-inference) by Cade Daniel et al.
- [vLLM会议](community/meetups.md)
