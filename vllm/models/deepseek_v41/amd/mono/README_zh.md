[English](README.md)

# 深度搜索-V4.1-闪光单个解码层 (gfx950,FlyDSL)

在MI355X上,一个合并的解码器层用于vLLM的解码步骤:注意,
注意力,注意力全部降低,FFN接,MoE和MoE
在两个持续发射中,一个层.一个层在整个层之外.
核保持了vLLM的注意力,
作为一个发射 (FFN发射).
ATOM 的V4.1单独解码
(ROCm/ATOM `atom/models/deepseek_v41/mono`) 是参考设计:接
及MoE阶段 ( `stages/` ) 和它们的框架 ( `common/` ) 适应
从此,每个文件都以其来源命名;注意阶段 (`attention/`) 是
新,读取vLLM的KV记录和重量.

## 范围

- 层:所有40层的整个层.K1取出剩余的
  没有折叠之前的输出,设置在0层 (嵌入式
  在四个流域中播放) 并且在一张英格拉姆写 (层1和14),
  vLLM 在指数来源 (2, 8, 14, 20 与
  它们的压缩机; 24, 28, 32, 36) K1 也提供了其标准输入和 bf16
  Qr,vLLM的压缩机和指标器运行在K1和K2之间,K2构建了
  开启的FFN服务于这些外层 (一个
  其他索引器. DSpark 草案的三个层相同.
  在自己的运行者 (128 专家 / 顶级-3,只有窗户关注
  区块的非因果性SWA行).
  路径自由相互交差 (在层边界的紧体相同).
- 步骤:仅解码 (FULL图或热情),M <=48行 (8请求 x 6
  它们是:Dspark代币),TP2 /TP4 /TP8 (gfx950),`fp8_ds_mla` KV记录 (ROCm),文字代币 (the
  路由偏差是`e_score_correction_bias`).
- 调整的构建 (`MonoBuild.tuned`):目标的压缩比-2层在TP2
  在gfx950上编译路径为这些步骤宽度调整,比特准确对比
  每个其他构建都编译不变的通用代码;它们有一个划痕
  在TP4和TP8上,每个层的K1 (DSpark的草案也是)
  通过定路径 (`MonoBuild.tuned_front`) 进行,
  基2和FFN发射 (`MonoBuild.tuned_seam`,在通用布局上).
  `MonoBuild.generic`也为它们构建了通用代码:
  测试的比特比特参考.
- 合同:`DeepseekV4DecoderLayer.forward`的入境:
  在`x`中 (以前的FFN输出,减少,bf16 [M, 5120]),`residual`
      (bf16 [M, 4, 5120]), `post_mix` [M, 4, 1], `res_mix` [M, 4, 4],
      `pre_mix` [M, 4] (f32, the previous seam's)
  在FFN接后的剩余产量 (降低),
      seam's post / comb / pre mixes.

## 发射

    K1  seam (stages/seam.py): slice (160 x 32 columns): fold x into the
        residual (post x + sum comb r), the collapsed input (pre . R'), partial
        mixes (fn . R') and sums of squares -> gate (S): 24 mixes -> pre / post
        / comb (Sinkhorn 20) -> norm (S): attn_norm -> vLLM MXFP8 -> X8
        attention front (attention/front.py): wqkv, q / kv norms + KV insert,
        wq_b + RoPE -> Q
    K2  attention back (attention/back.py): split attention, combine + inverse
        RoPE, wo_a, wo_b; the bf16 wo_b partial pushed to every rank
        FFN seam: reduce (the ranks' partials summed in rank order, fp32 ->
        bf16: the attention output), slice, gate, norm -> the MoE input (a
        tuned seam: reduce fused into the slice, then norm, then gate)
        MoE (stages/moe.py): xq, router (bf16 GEMV, f32 logits), route
        (sqrtsoftplus + bias, top-6, renormalized x 1.5), shared expert (MXFP8
        GEMVs, clamped SiLU), ug (MXFP4 x MXFP8 per expert of the step's
        union), down (+ routing weight, top-k order; + shared) -> push, rank-order
        sum -> out
    FFN K2 without the attention back: push (160 x 32 columns) of vLLM's
        unreduced wo_b output, as its bits, to every rank's attention region,
        then K2's FFN seam and MoE (the same code, `layer.run_ffn`)

## 执行模式和交付

- 网格 = 256个CTA (每个 CU,所有居民), 512个CTA线程,每阶段LDS
  一个阶段是一个任务表:CTA `b`运行任务 `b, b + 256, ...`,阶段
  消费者只在早期阶段等待,因此没有局
  电网是居民的.一个GEMV任务在投票之前发布其重量负载
  激活.
- 在发行中:标记对 (在一个8B存储中的值 +标签) 或简单数据 +
  标签是发射对时代 (K1 `2e + 1`,
  起或FFN发射 `2e + 2` ),一个设备词他们的CTA 0每次移动
  CTA标志着发射完成:没有步骤之间的清除,没有主机步骤,每一个争论
  一个固定装置指针 (图形安全).
- 跨行列:一个对称未存储缓冲一个行列 (aiter `UncachedIpcHeap`),
  每个级别都包含了每个同行的地址;推是系统范围的存储
  每个级别都运行相同的发射,所以时代一致;
  同类地区以时代等级交替,一个级别不能走两步前
  每个步骤都减少了每个级别的推力等待.

## 数学 (vLLM路径每一个阶段都复制)

- 接:aiter `mhc_fused_post_pre_delayed_rmsnorm` (后折叠顺序, fn as
  bf16 hi + lo,产品按顺序总结,Triton sigmoid / exp / rcp).
- 注意:vLLM的ROCm链.`mxfp8(x)`:每32个值一个E8M0,
  在`code = clamp(ceil(log2(amax / 448)) + 127, 0, 254)`中,重量为vLLM
  大行e4m3 [N,K]与[N/32,K/32]E8M0尺度 (共享复印件); KV
  记录如vLLM的插入写它们 (dims 0..447 e4m3与UE8M0每64个,
  RoPE dims bf16, 584 B);键 =滑动窗口加上压缩的顶部k
  在底部2中,有注意力洗器折叠.
- MoE:vLLM的路由器 (bf16门GEMV,f32logits,`topk_hash_softplus_sqrt`)
  和 AITER a8w4 `fused_moe` (插入门/上,旋转限制10,重量
  在一轮 (16,16) 混动和`shuffle_scale`顺序中;
  vLLM的MXFP8区块-32线路带 `silu_and_mul_with_clamp`.
- 所有减少:精确, fp32 在排序 -> bf16. vLLM的解码全部减少在
  M <= 48 在 INT4 快速降低门以下,所以vLLM也运行它们.

## 验证

- 每层对TP过程组中vLLM自己的模块 (`DeepseekV4MoE`,
  实际检查点的重量.
- 在一个HIP图中,一个类型的背向后层,冷重量,
  对于每层,M=1.48,TP2/TP4;然后e2e (AgentX,InferenceX#3690
  产品制品
