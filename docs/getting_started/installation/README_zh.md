[English](README.md)

# 装备

vLLM支持以下硬件平台:

- [GPU](gpu.md)]
    - [NVIDIA CUDA](gpu.md)
    - [AMD ROCm](gpu.md)
    - [Intel XPU](gpu.md)]
    - [果子](gpu.md) (通过 [vLLM-Metal](https://github.com/vllm-project/vllm-metal)) ]
- [CPU](cpu.md)]
    - [Intel/AMD x86](cpu.md#intelamd-x86)
    - [ARM AArch64](cpu.md#arm-aarch64)
    - [果 ](cpu.md#apple-silicon)
    - [IBM Z (S390X) ](cpu.md#ibm-z-s390x)

## 硬件插件

vLLM支持第三方硬件插件,这些插件在主要`vllm`存储库**之外.这些遵循[Hardware-Pluggable RFC](../../design/plugin_system.md).

所有支持的硬件列表可以在vLLM网站上找到,见[通用兼容性 - Hardware](https://vllm.ai/#compatibility).

如果您想添加新硬件,请联系我们在 [Slack](https://slack.vllm.ai/)或 [Email](mailto:collaboration@vllm.ai).
