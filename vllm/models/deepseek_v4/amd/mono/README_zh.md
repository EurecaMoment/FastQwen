[English](README.md)

# 深度搜索V4-Pro单个解码层 (gfx950,FlyDSL)

在MI355X上,一个合并的解码器层用于vLLM的解码步骤:注意,
注意力,注意力全部降低,FFN接,MoE和MoE
在两个持续发射中,一个层.
深度搜索-V4.1-闪光单个解码层 (`models/deepseek_v41/amd/mono`).
[ROCm/ATOM的V4.1单独解码](https://github.com/ROCm/ATOM/tree/97359d6df46c59736468168b7be8bc50b482a1a9/atom/models/deepseek_v41/mono)
是参考设计:其持续执行框架,同步,
这种应用是基于同行存储,mHC接口和MoE阶段的.
文件命名其ATOM起源,并保留对Advanced Micro的属性
在MIT许可证下,他们专注于
宽度和数值;注意阶段 (`attention/`) 读取vLLM的KV记录
和负载的重量.

## 范围

- 层:所有61个脊柱层的整个层 (CSA,压缩比 4;
  基数,比率128;层0-2按哈希路由).
  没有折叠之前的输出,在0层 (嵌入式广播)
  在K1和K2之间,每个层都交给vLLM其标准
  输入和bf16 qr (`select`):vLLM的压缩机运行在那里,并在CSA上
  然后,K2构建了键表,CSA上方-k通过
  从vLLM的c128a表中,区块表或HCA层的每一条压缩行
  (`global_keys`),最长的背景 (8192在1M):它的轮子,
  单个密码的密码只包含一个代币的密钥 (`bounded`).
  DSpark 导向层保持vLLM的路径;路径自由交互 (相同)
  在层边界的子).
- 步骤:仅解码 (FULL图或热情),M <= 64行 (8请求 x 7
  现金存储器 (DSpark) 代币和备用代币),TP8,`fp8_ds_mla` KV记录 (ROCm).
- 合同:`DeepseekV4DecoderLayer.forward`的入境:
  在`x`中 (以前的FFN输出,减少,bf16 [M,7168]),`residual`
      (bf16 [M, 4, 7168]), `post_mix` [M, 4, 1], `res_mix` [M, 4, 4] (f32)
  在FFN接后的剩余产量 (降低),
      seam's post / comb / pre mixes.

## 发射

    K1  seam (stages/seam.py): slice (224 x 32 columns): fold x into the
        residual (post x + sum comb r), partial mixes (fn . R') and sums of
        squares -> gate (S): 24 mixes -> pre / post / comb (Sinkhorn 20) ->
        norm (S): the collapse (pre . R'), attn_norm -> vLLM MXFP8 -> X8
        attention front (attention/front.py): wqkv, q / kv norms + KV insert,
        wq_b + RoPE -> Q; the normed input and qr out for vLLM's compressor
        and indexer
    K2  key table (attention/front.py, stage_kt), from the top-k the indexer
        selected after K1
        attention back (attention/back.py): split attention (each head's q
        RMSNorm scaling its scores), combine + inverse RoPE, wo_a, wo_b; the
        bf16 wo_b partial pushed to every rank, or to its columns' owner
        FFN seam: reduce (the ranks' partials summed in rank order, fp32 ->
        bf16: the attention output), slice, gate, norm -> the MoE input
        MoE (stages/moe.py): xq, router (bf16 GEMV, f32 logits), route
        (sqrtsoftplus + bias, top-6, renormalized x 2.5; a hash layer's experts
        given), shared expert (MXFP8 GEMVs, clamped SiLU), ug (MXFP4 x MXFP8 per
        expert of the step's union), down (+ routing weight, top-k order;
        + 分享) -> 推,排列数量 -> 出

## 执行模式和交付

- 网格 = 256个CTA (每个 CU,所有居民), 512个CTA线程,每阶段LDS
  一个阶段是一个任务表:CTA `b`运行任务 `b, b + 256, ...`,阶段
  消费者只在早期阶段等待,因此没有局
  电网是居民的.一个GEMV任务在投票之前发布其重量负载
  激活.
- 在发行中:标记对 (在一个8B存储中的值 +标签) 或简单数据 +
  标签是发射对时代 (K1 `2e + 1`,
  K2 `2e + 2`),一个设备词K2的CTA 0在每个CTA标记后移动
  发射完成:没有步骤之间的清除,没有主机步骤,每一个
  参数固定设备指针 (图表安全).步骤宽度和键表
  宽度有自己的划痕:在另一个布局下,一个对的标签词
  可能是简单的数据.
- 跨行列:一个对称未存储缓冲一个行列 (aiter `UncachedIpcHeap`),
  每个级别都包含了每个同行的地址;推是系统范围的存储
  每个级别都运行相同的发射,所以时代一致;
  同类地区以时代等级交替,一个级别不能走两步前
  每个步骤都减少了每个级别的推力等待.

## 数字

- 接:门是接器的`mhc_fused_post_pre_delayed_rmsnorm`减少 (后)
  折叠顺序, fn为 bf16 hi + lo,产品按顺序总结,Triton sigmoid /
  起的起器的`mhc_pre` (fp32中的四个流程 ->
  bf16, rsq(sum / H + eps), (x w) rstd). 门与fp32参考相匹配;
  子的合合是2E-3的.
- 注意:作为MXFP8的激活 (每32个值一个E8M0, `代码 =
  关键 ()  (log2 ((amax / 448)) + 127, 0, 254) `),其中vLLM的路径量化
  在fp32尺度上,每个128的核子与结果一致.
  随着vLLM加载它们的重量:wqkv,wo_b和在线器中共享的gate_up
  (16,16) 混动,其他的e4m3 [N,K]大行,
  `VLLM_ROCM_FP8_PADDING` 填充它们;检查站的128x128E8M0区块
  标记重复为 [N/32, K/32] (精确). KV记录如vLLM的插入写
  它们 (dims 0..447 e4m3 含UE8M0每64个,RoPE dims bf16, 584 B);软度
  在第二个基地,注意水槽被折叠.
- MoE:vLLM的路由器 (bf16门GEMV,f32logits,`topk_hash_softplus_sqrt`)
  和 AITER a8w4 `fused_moe` (插入门/上,旋转限制10,重量
  在一轮 (16,16) 混动和`shuffle_scale`顺序中;
  具有`silu_and_mul_with_clamp`的MXFP8线路.
- 全减小 (`stages/allreduce.py`):准确,排序 fp32 -> bf16. 一
  每个排列都将其部分推向每一个排列) 或,从42行,两个 (到
  列的所有者,总和并将bf16的总和推向其他列: 2 / tp
  结果与比特相同.

## 验证

- 每层对TP8过程组中vLLM自己的模块
  (`tests/models/test_dsv4_mono_numerics.py`),图中的协议
  通过真实模型进行随机重量重复
  (`tests/models/test_dsv4_mono_layers.py`);接口路径选择
  (`tests/models/test_dsv4_mono_decode.py`).
- 在一个HIP图中,一个类型的层次,冷重量,我们
  每层;然后e2e (GSM8K,GPQA-Diamond,AIME25,RULER NIAH,AgentX作为
  通过InferenceX来运行它.
