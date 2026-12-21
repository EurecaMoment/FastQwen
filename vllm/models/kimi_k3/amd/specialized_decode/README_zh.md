[English](README.md)

# 基米-K3专业解码 (MI355X)

在 MI355X (gfx950) 上的TP8上选择Kimi-K3的解码路径,遵循RFC #60904.
一个单一的正规解码或规格验证步骤,每行最多为16行.
作为持续的FlyDSL单核 (256个CTA,所有居民),
"层模式",在库存层循环中.TP所有减速器在内核上运行
一个同行记忆.

- **全层** (KDA):K1 (AttnRes,in_proj,f_b
  复发,关闭RMSNorm),然后是K2.
- **FFN层** (MLA,DCP1或DCP8):M1a (AttnRes,qkv_a和g_proj,q / kv
  RMSNorm, fp8 KV写本级代币, q_b, MXFP4 W_UK
  在每个级别的同行记忆中,AITER的MLA解码在这个级别的KV
  片,然后是K2,首先运行M1b (LSE组合每个级别的部分,
  光电 W_UV 在DCP1上,每个级别都包含了整个KV和一个MLA
  采用AITER的MLA解码来普通的q=1.
  M1a写一个bf16查询,然后K2运行M1c (FlyDSL),M1b将M1c的KV合并
  在这个投机的路径中,没有聚合和任何AITER解码.
- **FFN层M1不能提供** (普通在DCP1或DCP8处解码),
  在DCP8上进行投机解码:vLLM的AttnRes和MLA关注行动写
  o_proj 原因包括另一个MLA后端,一个KV缓存,
  不是fp8 E4M3,`VLLM_ROCM_USE_AITER_FP4BMM`未设置,或MLA重量M1不
  读一读.
- **K2**:o_proj+全减+MLP AttnRes,然后是隐藏的MoE (路由器,
  们的们,我们都在们的眼前. up_proj 没有任何
  最后的全部减小).

基米-K3.1 DSA 层正常运行它们的索引和稀疏的MLA,然后通过
对于o_proj和隐藏的MOE,关闭注意力输出到K2
保留K1/K2.预填,不支持的解码批次使用标准层路径.

核能读取vLLM的加载权重,KDA状态和MLA KV缓存.
核子子最大64行 ( `MAX_TOKENS` ),
但在32和64行时,他们输给了vLLM的解码,所以服务的步骤被限制在16
(`MAX_ROWS`).

## 允许

```bash
VLLM_ROCM_USE_AITER=1 VLLM_ROCM_USE_AITER_FP4BMM=1 \
  vllm serve <Kimi-K3> -tp 8 --max-num-seqs 1 \
  [--decode-context-parallel-size 8 --dcp-comm-backend a2a] --kv-cache-dtype fp8 \
  [--speculative-config '{"method": "dspark", "num_speculative_tokens": 7, ...}'] \
  --additional-config '{"decode_backend": "latency_specialized"}'
```

没有其他选项. `decode_backend=auto` (默认) 运行vLLM的解码.

## 支持的部署

在MI355X上,TP8具有所有256CU,平常解码在解码文本平行1或8,或
在解码文本平行1或8的投机解码,AITER
(`VLLM_ROCM_USE_AITER=1`:K2的MoE是AITER的SiTU MXFP4MoE),BF16 conv / FP32
对于投机解码,`--max-num-seqs`是1,2,4或8,
具有max_num_seqs x (num_speculative_tokens + 1) <= 16 (一个完整的步骤是一个
投机DCP1仅运行M1c: 3或7个投机代币,
max_num_seqs  M1 假设没有KV缓存间接 (它写着插槽
vLLM 图),但在DCP8 vLLM 艾特尔的MLA后端在Interleave1服务于DSpark
只有一个.

M1还需要`ROCM_AITER_MLA`注意力后端 (它读取AITERMLA的解码
作为一个Fp8 E4M3 KV缓存 (`fp8`或 `fp8_e4m3`) 和MLA的W_UK / W_UV
光电器 MXFP4 光 ( `VLLM_ROCM_USE_AITER_FP4BMM=1` 没有他们,
运行vLLM的注意力运作,然后K2和启动日志为什么.
在DCP1或DCP8的普通解码和在DCP8上的投机解码;
基达层运行K1和K2无论哪个方向.

支持KV转移仅限于内置的MORIIO READ和WRITE消费者,
这是一个内置的月饼消费者.
保持生产者在`decode_backend=auto`上,并使用相匹配的缓存布局.

如果您要求专业解码的其他任何东西,启动失败了一个
`ValueError` 列出所有不支持的设置:

- **在模型的`__init__`:**流程中配置,数据,专家或预填
  环境平行性,EPLB,DBO,LoRA,AITER关闭,无支持的KV连接器,
  导航专家采集,睡眠模式,CPU重量卸载,重量更新,
  未经使用的max_num_seqs/投机代币/DCP,
  适应验证,动态投机解码,重播SSM/恢复SSM,
  `STOCK_TORCH_COMPILE` 另一个模型的形状,另一个GPU.
- **当模型状态构建执行器时,加载权重:**每个内核
  层的重量形状和类型以及MoE后端 (`AITER_MXFP4_BF16`,K3
  每个MLA层的注意力后端,形状,门口,DCP设置,fp8 E4M3
  缓存和bmm权重决定M1或vLLM的操作 (不是拒绝普通的
  解码或在DCP8处.
- **KV缓存,在每个结合:**KDA状态类型和布局,
  在 MLA 缓存中,是 fp8 密集的行列.

每个总裁都同意每一个判决,

## 步骤

`plan()` 它们每一步都会一次运行.
规律解码或规格验证步骤,其宽度是构建宽度之一:
没有投机,每个请求都通过`min(max_num_seqs, 16)`计算;
每个乘倍的`num_speculative_tokens + 1`到
要求`max_num_seqs` (最多16行).在M1中,MLA层的元数据
必须同意 (纯解码,相同的宽度,AITER的非Gluon解码).
步骤运行vLLM的层次:预填充,混合,宽和PIECEWISE步骤
在一个配置配置为投机的常规解码步骤也运行vLLM的
由于其内核为配置的投机宽度而构建
而不是每次请求的一行.

在FULL图表下,计划在采集时被入.  vLLM 采集的尺寸不是
复制的请求数量较小,而不是图表的整个请求.
要求得到保留的零状态插槽和一个被接受的代币,以及内核
为了准确地捕捉到每一个宽度,
`--cudagraph-capture-sizes`.

每次发射的邮箱标签是步骤时代和一个插槽:K1和M1a使用层
参数,K2 (和它运行的M1b) 128 + 层指数.
区域,然后是M1a的集成查询,然后是 M1b的部分 (仅在DCP8中的M1).
在 K2 的全部减小后,每一个级别
超过其M1b.

## 失败停止

每个内核等待都会在10秒后放弃.
后期等待即出) 停止等待,所以一个停滞不前的同行
失败了每一个级别,而不是挂了他们.

每个步骤,`compute_logits`排队一个不阻的副本的排名的`FAILED`
每16个步骤,TP的排名都同意,
然后每个级别都在同一步骤上升,所以引擎停止.
一个单独升级的等级将让其他人等待在下一个
一切都是永恒的.

检测需要大约16个步骤,因此失败步骤的标记可以达到
在发动机停止之前,客户端. 零延迟检查需要一个核心,
一个后续调查.

`tests/models/kimi_k3/amd_specialized_decode/test_engine_fault.py` 置一个等级
一个服务模型,检查发动机停止.

## 布局

模型文件只需要: `linear.py`
(`__init__`中的配置检查,`plan_specialized_decode`的 `forward`,
在层循环中的`step.layer(i)`,在层循环中的`after_specialized_decode_step`
`compute_logits` ),  `model.py` ( `get_model_state_cls` ) 和 `mla.py`
( `skip_o_proj` ) 模型以外没有任何变化:M1a编写查询
AITER的cprr解码板为 (例如96>128头) 和`runtime/mla.py`手
在后端的填充副本的位置,将其转换为`forward_mqa`.

```text
hooks.py         SpecializedDecodeMixin: the model-side hooks
model_state.py   KimiK3ModelState: builds the executor after load, binds KV caches
runtime/
    __init__.py  DecodeConfig, specialized_decode_config(), unsupported(),
                 m1_reasons()
    decode.py    SpecializedDecode: plan() -> Step, Step.layer(i), prepare_kv(),
                 after_step()
    guards.py    weight and KV cache refusals, the fail-stop watch
    layers.py    the layer kernels: vLLM tensors -> launches
    mla.py       the MLA layers' decode as vLLM ops: the step's context,
                 AITER's decode (the M1a / M1b reference)
    runner.py    per-rank launch state: scratch, step epoch, health, peers
    peer.py      peer memory and TP agreement (adapted from ROCm/ATOM, MIT)
mono/            kernel source
    layer.py     K2
    attention/   kda.py (K1), mla.py (M1a), mla_back.py (M1b), back.py
    stages/      moe.py, gemv.py
    common/      device ops, mailbox sync, MX helpers, plan / build keys
                 (adapted from ROCm/ATOM atom/mono, MIT)
    abi.py       the error-word layout
```
