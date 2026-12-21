[English](README.md)

# 密斯特拉尔大4专业解码 (MI350X / MI355X)

在 gfx950 上的 TP4 上,为 Mistral Large 4 进行选择解码路径:
RFC #60904. 一个纯解码步骤,包括1,2或4个请求 (每个代币) 运行
每个MoE解码器层 (1-71) 作为一个持续的FlyDSL单核发射 (256
在"步骤模式"中:专业解码运行整个
每次发射都覆盖输入
RMSNorm,Q/潜伏KV预测,使用SSMax和LeRoPE,DSA指标
(预测,密钥缓存写,得分和精确的2048),稀少的MLA,o_proj,
路由器 (softmax top-4),共享和路由MXFP4专家以及TP
嵌入式,密集层0和
最终标准运行vLLM的模块.

核是ROCm/ATOM的单个解码核,适用于ML4层:没有
在查询和索引查询上,LayerNorm'd索引输入,
软max路由,NoPE层,KV共享层 (39, 43, ... 71
密封存储器 (Layer 35) 和指数共享层 (4k+1,4k+2 k >=4重用
层4k的顶部k.

## 允许

```bash
VLLM_FP8_MOE_REQUANT=mxfp4 VLLM_FP8_MOE_REQUANT_ACT=a4w4 \
vllm serve <Mistral-Large-4> -tp 4 --dtype bfloat16 \
  --additional-config '{"decode_backend": "latency_specialized"}'
```

`--monokernel` 并且在内核配置上也可以实现.
`decode_backend=auto` (默认) 运行了vLLM的解码.
其他选择.

## 支持的部署

在 gfx950 上的 TP4,所有256 CU;模型运行器 V2;在 FP8 中隐藏的 KV缓存
(E4M3与KV尺度1.0,默认ROCm) 或bf16,具有一个区块大小
倍于16 (DSA索引器的FP8密钥缓存共享其区块ID);
专家在AITER的a4w4MXFP4存储器 (`AITER_MXFP4_MXFP4`,
例如,区块FP8检查点在负载时重新定量化如上所示.
导向专家和两个缓存.
重量被重新填写为核子的格式 (4.17 GiB/级) 和
分享的专家将用相同的定量器重新定量化为MXFP4;
在vLLM的内存配置前发生,所以KV缓存是大小的
在它.

如果要求专业解码为其他任何东西,启动失败
一个`ValueError`列出所有原因 (默认拒绝):

- **在模型的`__init__`** (`runtime/spec.py`) 中配置:流程,数据,
  专家,解码或预填文本平行性,EPLB,DBO/ ubatching,LoRA,
  连接器或卸载,导航专家采集,投机解码
  除了DSpark (或动态,或超过11个投机代币),睡眠模式,权重转移,CPU权重卸载,库存火.compile,V1
  模型运行器,FP8 (E4M3) 或bf16以外的KV缓存d类型,区块大小
  这不是16的倍数,区块FP8专家没有重新定量化为a4w4.
- **加载模型,当模型状态构建解码** (`runtime/guards.py`):
  混合层 (一个密集层,然后是MoE层,其种类的核子
  构建),每个内核层的重量类型和形状,MoE后端,
  机器人/飞DSL/gfx950 / 256 CU.
- **KV尺度,负载后** (`runtime/runner.py`):一个FP8隐藏缓存
  KV 尺度不是1.0 (内核读写不测量).
- **预存,在第一个计划步骤**:每个层的隐藏和索引预存
  d类型,形状和连接性,以及共享的区块ID.

每个总裁都同意每一个判决,

## 步骤

`plan()`每次运行一次.它选择了单纯的解码步骤.
列数为构建宽度之一,为1,2或4 (`DecodeConfig.widths`:
vLLM的FULL图像采集尺寸,因此图表将重新解码片批量;
每个其他步骤都运行vLLM的
层:预填,混合,更宽 (5+要求),其他尺寸的热情步骤和
决定读取主机元数据,每个级别都相同.
在第一个版本中,每个宽度和层类型 (12个发射器) 构建一个内核.
8行发射是正确的,但测量速度比
在8个请求时,vLLM的层,所以它没有被服务.

在DSpark (`--speculative-config '{"method": "dspark", ...}'`) 中,一个目标
验证步骤是每次请求的`q = num_speculative_tokens + 1`连续行
(核心的`index_request_width`;每个行的因果范围来自其
核的单个请求区块,`q`
排行 (`DecodeConfig.q`,`widths = (q,)`);两个请求 (8排行在`q = 4`)
测量速度比vLLM的层慢,并运行它们,
目标`aux_hidden_state_layers`的残留流量被克隆
对于DSpark草案的发射.

## 失败停止

每次在内核等待都会在10秒后放弃,放弃就会给出一个固的错误词
在每个阶级 (每个阶级的对称性同等缓冲),
在每一个前进,单个或股票,渴望或重演之后,
设备侧断言 (`torch._assert_async`) 检查了单词.
GPU 排队:没有一步的后续工作运行,工人堕胎和引擎
没有一个失败的标志到达客户. 支票成本约1美元.
每次发射 (单词和时钟每32次等候投票都会被阅读).

## 布局

模型文件只调用:`model.py` (该文件是
在 `MistralLarge4Model.__init__`, `plan` / `run`/ `after_step`中进行配置检查
编码器:`forward`,`get_model_state_cls`) 和`../model_state.py` (构建解码器
后载) `pixtral.py`将`get_model_state_cls`从其文本模型中传输.

```text
runtime/
    __init__.py  DecodeConfig, specialized_decode_config()
    spec.py      the switch and the config refusals (side-effect free)
    guards.py    loaded-model, device and cache refusals
    decode.py    SpecializedDecode: plan() -> Step, run(), after_step(), close()
    runner.py    per-rank launch state: weights, launchers, scratch, peers, fault word
    weights.py   vLLM modules -> kernel arguments; layer kinds
    variants.py  the kernel package loaded once per layer kind (RoPE / NoPE / NoPE+KV-share)
mono/            kernel source (adapted from ROCm/ATOM atom/models/glm52/mono, Apache-2.0)
    kernel.py    the layer kernel; layout.py, geometry*.py, op.py (host wrapper)
    common/      device ops, mailbox sync, peer memory, weight packing
                 (adapted from ROCm/ATOM atom/mono, MIT)
```

试验:`tests/models/mistral/mistral_large4/amd_specialized_decode/` (CPU:开关,
拒绝,层类型,步骤路由).
