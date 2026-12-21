[English](README.md)

# 斯斯卡解码单核 (MI355X,FlyDSL)

在 MI355X上使用 `--monokernel` 的`MuseSparkForCausalLM`:解码器层1-60
随着持续的FlyDSL发射,从一个层的
关注输出到下一个层的q,o-gate和KV插入.  vLLM 自己的
注意操作在发射之间运行,除了发射运行
单个注意力 (下面); 层 0,层 61 和每个步骤内核不
覆盖vLLM的库存路径.

## 范围

- 部署 (启动时检查;无法运行内核的部署
  升级:gfx950 256 CU,子平行尺寸 8
  `--enable-expert-parallel` (线性定位,每位专家有32名,没有EPLB),
  没有PP/DP/DCP/PCP,Qark OCP-MXFP4 W4A4专家对`AITER_MXFP4_MXFP4`
  (混合的权重和秤),融化的QK标准/ROPE/KV插件,
  `ROCM_AITER_FA` 具有LBHNC布局中的bf16KV缓存 (区块大小16),
  有7个抽象代币的DSpark,没有LoRA,睡眠模式或重量转移,没有KV
  连接器或卸载.
- 步骤 (每一次向前检查;其他任何东西都在库存中):均解码
  验证1-16个请求 x8个代币,FULL CUDA图表或热情.
  8 / 16行运行K3 (S = 8 / 16); 24-128行运行HA + HM + HB与行
  填充到 S = 32 / 64 / 96 / 128 (`nrows` = 实际行).

## 发射 (层i,1 <= i <= 60)

    K3  o-norm x gate, o_proj, all-reduce, attention boundary (post-attn norm,
        gated residual, pre-FFN norm), router + pre-expert projection, top-8,
        pre-expert norm, the local experts (gate-up, SwiGLU, down, post-expert
        norm, weighted sum), EP all-reduce, post-expert projection, FFN
        boundary (post-FFN norm, gated residual, layer i+1's input norm),
        layer i+1's QKV + O-gate GEMV, QK-norm, RoPE, KV insert
    HA  K3 up to the pre-expert norm; the residual stream token-sharded
    HM  the local experts; the partials pushed to their owner ranks
    HB  EP reduce, post-expert projection, FFN boundary, QKV, KV insert; the
        stream all-gathered only where a full copy is read (DSpark aux layers,
        layer 61)

聚焦注意力:在8,16和24-32行,
检查K3_i / HA_i (`kernels/attn_frag.py`) 的头部注意力
在vLLM的操作中:分为256个CTA
(请求,kv头,键范围),然后在o_proj之前合并.它读到层i
在之前的发射中,层i的bf16KV缓存通过其KV缓藏
集团的`block_table` (int32) 和`seq_lens`
层的注意力插件,而对于滑动窗口层的vLLM的窗口 (2047, 0)
构建阶段区块的ID为 up
对于 1M 键来说,一个请求;在一个更大的 `max_model_len` 每一个层运行 vLLM 的
40-128行保持vLLM的操作.

## 与vLLM的合同

- 权重:从vLLM的参数中读取 (`kernels/`构建取
  vLLM的布局):QKV + O-gate 排列中`[q | k | v | o_gate]`,
  `o_proj` 输出乘法在 (行) 中折叠的 fp32路由器
  `[32 r, 32 r + 32)` ),  `pooler` 现在, `unpooler` 专家们在
  `shuffle_weight(layout=(16, 16))` 然后,子. `e8m0_shuffle` 现在,我们要去.
  标准乘法是小 bf16副本 (`weight + gain_center`).
- KV:层i+1的`kv_cache``[block][kv head][16 tokens][K 64 | V 64]` bf16
  而其集团的`slot_mapping` (`slot < 0` =图表填充,跳过);
  阻塞步骤是一个发射论点.
- 聚焦注意力:一个描述表一个构建和步骤形状 (10字 a
  层:q,KV缓存和区块步骤,区块表和排行步骤,seq_lens,
  输出,划分,请求数量,规模).
  在图片采集过程中第一次看到的置缓冲拷贝.
- 没有QK尺度的q叶子:适用于vLLM的注意力
  `0.125 * qk_scale_factor`作为其软max尺度.
- 同行:一个`cudaMalloc`缓冲一个级别和构建,通过每个级别打开
  在TPCPU组上交换的IPC处理器 (平面设备内存,而不是CPU
  缓冲器分配在加载时间和
  每个发射参数都是固定的指针,所以发射被采集在
  查看vLLM的完整图表.
- 健康:等待同行排名时间,而不是挂在
  在建筑的健康词中记录;`compute_logits`复制它们
  每64个步骤都不同步,并在时间间隔上提升.

## 数字

核心保持MoE激活在bf16 (MXFP4重量xbf16)
库存W4A4路径量化了专家输入和SwiGLU
输出到MXFP4,因此`--monokernel`输出与库存路径不同 (和
预填料使用 W4A4 其他差异是减少顺序
(路由器,GEMV,排列顺序下降) 和bf16标准乘法.
