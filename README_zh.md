[English](README.md)

<!-- markdownlint-disable MD001 MD041 -->
<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/vllm-project/vllm/main/docs/assets/logos/vllm-logo-text-dark.png">
    <img alt="vLLM" src="https://raw.githubusercontent.com/vllm-project/vllm/main/docs/assets/logos/vllm-logo-text-light.png" width=55%>
  </picture>
</p>

<h3 align="center">
简单,快速,便宜的法学士服务给所有人
</h3>

<p align="center">
| <a href="https://docs.vllm.ai">  <b> 文件 </b>  </a> | <a href="https://blog.vllm.ai/">  <b> 博客 </b>  </a> | <a href="https://arxiv.org/abs/2309.06180">  <b> 纸 </b>  </a> | <a href="https://x.com/vllm_project"><b>Twitter/X</b></a> | <a href="https://discuss.vllm.ai">  <b> 用户论坛 </b>  </a> | <a href="https://slack.vllm.ai">  <b> 开发人员Slack </b>  </a> |
</p>

🔥我们建立了一个vLLM网站,帮助您开始使用vLLM. 请访问 [vllm.ai](https://vllm.ai)]了解更多.
对于活动,请访问 [vllm.ai/events](https://vllm.ai/events),加入我们.

---

## 关于

vLLM 是一个快速和易于使用的LLM推断和服务图书馆.

首先是在"天空计算实验室"开发的 ](https://sky.cs.berkeley.edu) 在伯克利大学, vLLM 已成长为由2000多名贡献者组成的数十个学术机构和公司的多元社区建立和维护的最活跃的开源人工智能项目之一.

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
- 支持NVIDIAGPU,AMDGPU,英特尔GPU和x86/ARM/PowerPCCPU. 此外,包括谷歌TPUs,英特爾高迪,IBM Spyre,华为升级,反叛NPU,果,MetaXGPU,IluvatarCoreX GPU等多种硬件插件.

在Hugging Face上,vLLM无支持200多个模型架构,包括:

- 只有解码器的LLM (例如,Llama,Qwen,Gemma)
- 专家合并法学 (例如Mixtral,DeepSeek-V3,Qwen-MoE,GPT-OSS)
- 混合注意力和状态空间模型 (例如,Mamba,Qwen3.5)
- 多模式型车型 (例如,LLaVA,Qwen-VL,Pixtral)
- 嵌入和检索模型 (例如,E5-Mistral,GTE,ColBERT)
- 奖励和分类模型 (例如,Qwen-数学)

支持型号的完整列表 [这里] ](https://docs.vllm.ai/en/latest/models/supported_models.html) 现在,我们要去.

## 开始

安装vLLM与[`uv`](https://docs.astral.sh/uv/) (建议) 或`pip`:

```bash
uv pip install vllm
vllm download-kernels  # precompiled kernels for faster startup
```

或[从源](https://docs.vllm.ai/en/latest/getting_started/installation/gpu/index.html#build-wheel-from-source)构建开发.

访问我们的 [文件](https://docs.vllm.ai/en/latest/)了解更多.

- [安装](https://docs.vllm.ai/en/latest/getting_started/installation.html)
- [快速启动](https://docs.vllm.ai/en/latest/getting_started/quickstart.html)
- [支持型号列表](https://docs.vllm.ai/en/latest/models/supported_models.html)

## 贡献

我们欢迎任何贡献和合作.
请查看 [如何参与VLLM](https://docs.vllm.ai/en/latest/contributing/index.html)的贡献.

## 引用

如果您在研究中使用vLLM,请引用我们的 [论文](https://arxiv.org/abs/2309.06180):

```bibtex
@inproceedings{kwon2023efficient,
  title={Efficient Memory Management for Large Language Model Serving with PagedAttention},
  author={Woosuk Kwon and Zhuohan Li and Siyuan Zhuang and Ying Sheng and Lianmin Zheng and Cody Hao Yu and Joseph E. Gonzalez and Hao Zhang and Ion Stoica},
  booktitle={Proceedings of the ACM SIGOPS 29th Symposium on Operating Systems Principles},
  year={2023}
}
```

## 联系我们

<!-- --8<-- [start:contact-us] -->
- 对于技术问题和功能要求,请使用GitHub [问题](https://github.com/vllm-project/vllm/issues)
- 请使用[vLLM论坛](https://discuss.vllm.ai)]
- 为了协调贡献和发展,请使用[Slack](https://slack.vllm.ai)]
- 对于安全披露,请使用GitHub的 [Security Advisories](https://github.com/vllm-project/vllm/security/advisories)功能
- 对于合作和合作,请联系我们@vllm.ai](mailto:collaboration@vllm.ai)
<!-- --8<-- [end:contact-us] -->

## 媒体套件

- 如果您希望使用vLLM的标志,请参阅[我们的媒体套装 repo](https://github.com/vllm-project/media-kit)]

## 部署配置

本 fork 保留上游 vLLM 文档，并增加用于四张 NVIDIA A100 GPU 的 Qwen3.8-Flash-Next BF16 服务配置。具体运行时、上下文、主机内存及 CUDA 兼容要求见[部署指南](deploy/g3006/README.md)。其他 vLLM 硬件的支持以相应的上游安装说明为准。
