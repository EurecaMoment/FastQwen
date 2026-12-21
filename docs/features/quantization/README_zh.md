[English](README.md)

# 量化

量化将模型的精度减去,以减少内存足迹,从而允许在更广泛的设备上运行大型模型.

一个小提议
    To get started with quantization, see [LLM Compressor](llm_compressor/README.md), a library for optimizing models for deployment with vLLM that supports FP8, INT8, INT4, and other quantization formats.

下列是vLLM所支持的量化格式:

- [自动AWQ](auto_awq.md)]
- [BitsAndBytes](bnb.md)]
- [GPTQModel](gptqmodel.md)]
- [智能神经压缩器](inc.md)]
- [LLM压缩机](llm_compressor/README.md)]
    - [FP8 W8A8](llm_compressor/fp8.md)
    - [INT4 W4A16](llm_compressor/int4.md)]
    - [INT8 W4A8](llm_compressor/int8_w4a8.md)
    - [INT8 W8A8](llm_compressor/int8_w8a8.md)
- [NVIDIA模型优化器](modelopt.md)
- [在线量化](online.md)
- [AMD Quark](quark.md)]
- [量化KV Cache](quantized_kvcache.md)
- 鱼 ](torchao.md)
- [FP8 ViT编码器注意](fp8_vit_attn.md)

## 选择每次定量化的线性后端

对于所有量化线性层,`--linear-backend`选择一个后端.
使用多个线性量化方案的混合精度模型,使用
对于单个方案来说,`linear_backend_per_quant`将退出后端:

```bash
vllm serve <model> \
  --linear-backend cutlass \
  --kernel-config '{"linear_backend_per_quant":{"nvfp4_w4a16":"humming"}}'
```

在这里,NVFP4 W4A16线性层使用Humming,而其他所有量化线性层
通过数量化覆盖优先于
`--linear-backend` 无过度使用的方案继续使用全球
设置,包括在`auto`时自动选择.

## 哈达马德输入转换器 (QuIP)

压缩电压 NVFP4 检查站与QuIP式哈达马德输入转换 (`transform_config`与`type: hadamard`和`head_dim`为 16, 32, 64 或 128) 在计算能力10.0及新版本的Humming后台默认运行.哈达马尔与输入量化融合,并且使用了检查站所声明的激活d类型,没有返回16位激活.

其他转换器,旧的GPU和非`auto`或`humming`的明确`--linear-backend`使用通用转换路径,该路径在选择的内核之前单独应用转换.

记住!
    The `fp_quant` quantization method and the QuTLASS backend have been removed. Use a compressed-tensors checkpoint instead.

记住!
    Marlin kernels no longer quantize activations to INT8 or FP8, and the `VLLM_MARLIN_INPUT_DTYPE` environment variable has been removed (setting it is an error). Marlin always runs with 16-bit activations. To run GPTQ, AWQ, or compressed-tensors weight-only checkpoints with 8-bit activations (W4A8), use the `humming` quantization method and set the activation dtype with `VLLM_HUMMING_INPUT_QUANT_CONFIG`, for example:

    ```bash
    VLLM_HUMMING_INPUT_QUANT_CONFIG='{"dtype":"int8"}' \
      vllm serve <model> --quantization humming
    ```

    Use `{"dtype":"float8e4m3"}` for FP8 activations. Checkpoints that declare 8-bit activations, such as compressed-tensors W4A8, select a kernel that supports them automatically.

## 激活量化回落

一个量化检查点 (或`--quantization` / `--quantization-config`) 要求重量和激活方案,例如FP8 W8A8或NVFP4 W4A4.当运行请求激活量化的内核无法用于设备或部署时,vLLM默认地返回一个仅重量内核 (马林,霍明,CPU W8A16内核) 保持量化重量,但运行激活在16位,因此W8A8运行为W8A16和W4A4作为W4A16. 这不需要准确性,但不是检查点进行校准和基准的方案,并且被记录一次作为警告:

```text
MarlinExperts runs QuantKey(...) activations as unquantized. Set VLLM_STRICT_QUANT_SCHEME=1 to forbid this fallback.
```

设置`VLLM_STRICT_QUANT_SCHEME=1` (默认`0`) 禁止这些倒退. 核选择然后跳过不会运行请求激活量化的内核,并继续下去优先级列表,所以它仍然可以降落在一个更慢的内核上 (例如 NVFP4模拟).如果没有内核留下,或者明确要求的`--moe-backend` / `--linear-backend`不能运行该方案,启动失败了原因.

严格模式只涵盖在内核选择时放弃或更改请求的激活量化.它不涵盖在选择内核内的重量要求中添加激活量化的后端,或每个形状和每批量的后退.

## 支持的硬件

下面的表显示了vLLM中的各种量化实现与不同的硬件平台的兼容性:

<style>
td:不是(:第一孩子) {
  文本配线:中心 !重要;
}
td {
  填充:0.5rem!重要;
  白空:现在拉普;
}

th {
  填充:0.5rem!重要;
  最小宽度: 0 !重要;
}

第一个孩子
  写作方式:垂直式;
  转换:旋转180度
}
</style>

| 实施            | 伏尔塔 | 图灵 | 珀 | 艾达 | 车 | AMD GPU | 英特尔GPU | x86 CPU | 臂部CPU |
| ------------------------- | ----- | ------ | ------ | --- | ------ | ------- | --------- | ------- | ------- |
| 其他类型                       | ❌    | ✅︎     | ✅︎     | ✅︎  | ✅︎     | ❌      | ✅︎        | ✅︎      | ❌      |
| 其他类型                      | ✅︎    | ✅︎     | ✅︎     | ✅︎  | ✅︎     | ❌      | ✅︎        | ✅︎      | ❌      |
| 马林 (GPTQ/AWQ/FP8/FP4) | ❌    | ✅︎*    | ✅︎     | ✅︎  | ✅︎     | ❌      | ❌        | ❌      | ❌      |
| 密码压缩机 INT8 (W8A8)| ❌    | ✅︎     | ✅︎     | ✅︎  | ✅︎     | ❌      | ❌        | ✅︎      | ✅︎      |
| 密码压缩机 INT8 (W4A8)| ❌    | ❌     | ❌     | ❌  | ❌     | ❌      | ❌        | ❌      | ✅︎      |
| 电压机 FP8 (W8A8) | ❌    | ❌     | ❌     | ✅︎  | ✅︎     | ✅︎      | ❌        | ❌      | ❌      |
| 位和字节              | ✅︎    | ✅︎     | ✅︎     | ✅︎  | ✅︎     | ❌      | ❌        | ❌      | ❌      |
| 深度速度FP               | ✅︎    | ✅︎     | ✅︎     | ✅︎  | ✅︎     | ❌      | ❌        | ❌      | ❌      |
| 其他类型                      | ✅︎    | ✅︎     | ✅︎     | ✅︎  | ✅︎     | ✅︎      | ❌        | ❌      | ❌      |

- 伏尔塔指SM 7.0,图灵为SM 7.5,阿珀为SM 8.0/8.6,Ada为SM 8.9,Hopper为SM 9.0.
- ✅︎ 表示量化方法在指定硬件上支持.
- 表示已指定硬件不支持量化方法.
- 所有英特尔高迪量化支持已迁移到 [vLLM-Gaudi](https://github.com/vllm-project/vllm-gaudi).
- *Turing不支持Marlin MXFP4.

记住!
    For information on quantization support on Google TPU, please refer to the [TPU-Inference Feature Matrix](https://docs.vllm.ai/projects/tpu/en/latest/features/#quantization-support) documentation.

记住!
    This compatibility chart is subject to change as vLLM continues to evolve and expand its support for different hardware platforms and quantization methods.

    For the most up-to-date information on hardware support and quantization methods, please refer to [vllm/model_executor/layers/quantization](../../../vllm/model_executor/layers/quantization) or consult with the vLLM development team.

## 树外量化插件

vLLM支持使用`@register_quantization_config`装饰器进行自定义的登记,树外的量化方法.这允许您在不修改vLLM代码库的情况下实现和使用您自己的量化方案.

### 登记定制量化方法

为了注册一个定制量化方法,创建一个从`QuantizationConfig`继承的类,并用`@register_quantization_config`装饰它.`get_quant_method`根据层类型发送到适当的量化方法:

```python
import torch
from vllm.model_executor.layers.quantization import (
    register_quantization_config,
)
from vllm.model_executor.layers.quantization.base_config import (
    QuantizationConfig,
    QuantizeMethodBase,
)
from vllm.model_executor.layers.linear import LinearBase
from vllm.model_executor.layers.fused_moe import FusedMoE

@register_quantization_config("my_quant")
class MyQuantConfig(QuantizationConfig):
    """Custom quantization config."""

    def get_name(self) -> str:
        return "my_quant"

    def get_supported_act_dtypes(self) -> list:
        return [torch.float16, torch.bfloat16]

    @classmethod
    def get_min_capability(cls) -> int:
        # Minimum GPU compute capability, -1 for no restriction
        return -1

    @staticmethod
    def get_config_filenames() -> list[str]:
        # Config files to search for in model directory
        return []

    @classmethod
    def from_config(cls, config: dict) -> "MyQuantConfig":
        # Create config from model's quantization config
        return cls()

    def get_quant_method(
        self, layer: torch.nn.Module, prefix: str
    ) -> QuantizeMethodBase | None:
        # Dispatch based on layer type
        # NOTE: you only need to implement methods you care about
        if isinstance(layer, LinearBase):
            return MyQuantLinearMethod()
        elif isinstance(layer, FusedMoE):
            return MyQuantMoEMethod(layer.moe_config)
        return None
```

### 需要的定量化Config方法

您的定制`QuantizationConfig`子类必须实现以下抽象方法:

| 方法 | 描述 |
| ------ | ----------- |
| `get_name()` | 返回量化方法的名称 |
| `get_supported_act_dtypes()` | 返回支持激活类型的列表 (例如,`torch.float16`) |
| `get_min_capability()` | 返回最小GPU计算能力 (例如,Ampere的80个,没有限制的 -1个) |
| `get_config_filenames()` | 返回配置文件名列表,在模型目录中搜索 |
| `from_config(config)` | 从模型的定量化配置命令中创建配置的类型方法 |
| `get_quant_method(layer, prefix)` | 返回给定层的量化方法,或者跳过`None` |

### 运用量化线性方法

对于线性层来说,从`get_quant_method`返回`QuantizeMethodBase`子类.你可以作为起点扩展`UnquantizedLinearMethod`:

```python
from vllm.model_executor.layers.linear import UnquantizedLinearMethod

class MyQuantLinearMethod(UnquantizedLinearMethod):
    """Custom quantization method for linear layers."""

    def create_weights(
        self, layer: torch.nn.Module, *weight_args, **extra_weight_attrs
    ):
        # Create quantized weights for the layer
        ...

    def apply(
        self,
        layer: torch.nn.Module,
        x: torch.Tensor,
        bias: torch.Tensor | None = None,
    ) -> torch.Tensor:
        # Apply custom quantization logic here
        ...
```

### 实施量化MOE方法

对于专家混合模型 (MoE) 返回一个 `FusedMoEMethodBase` 亚类 `get_quant_method` 你可以用 `UnquantizedFusedMoEMethod` 跳过MOE量化:

```python
from vllm.model_executor.layers.fused_moe.layer import UnquantizedFusedMoEMethod
from vllm.model_executor.layers.fused_moe.fused_moe_method_base import (
    FusedMoEMethodBase,
)
from vllm.model_executor.layers.fused_moe.config import FusedMoEQuantConfig

class MyQuantMoEMethod(FusedMoEMethodBase):
    """Custom quantization method for MoE layers."""

    def create_weights(
        self,
        layer: torch.nn.Module,
        num_experts: int,
        hidden_size: int,
        intermediate_size_per_partition: int,
        params_dtype: torch.dtype,
        **extra_weight_attrs,
    ):
        # Create quantized weights for the MoE layer
        ...

    def apply(
        self,
        layer: torch.nn.Module,
        router: "FusedMoERouter",
        x: torch.Tensor,
        router_logits: torch.Tensor,
    ) -> torch.Tensor:
        # Apply MoE computation with quantized weights
        ...

    def get_fused_moe_quant_config(
        self, layer: torch.nn.Module
    ) -> FusedMoEQuantConfig | None:
        # Return the MoE quantization configuration
        ...
```

参见`vllm/model_executor/layers/quantization/fp8.py`中的`Fp8MoEMethod`等现有实现.

### 使用插件

一旦注册,您可以使用vLLM的定制量化方法:

```python
# Register your quantization method (import the module containing your config)
import my_quant_plugin

from vllm import LLM

# Use the custom quantization method
llm = LLM(model="your-model", quantization="my_quant")
```

对于插件系统的更多信息,请参阅 [插件系统文档](../../design/plugin_system.md).
