[English](Readme.md)

# 机床 (混合精密切割机基GEMM)

马切特是马林内核的灵性继承者,但适用于霍珀架构,并基于Cutlass.

## 概述

马切特有效地执行

```python
scale_type = w_s.dtype
compute_type = a.dtype
out = (w_q.to(scale_type) * w_s - w_z.to(scale_type)) @ a
```

在`w_q`是量化权重矩阵时,`w_s`就是量化尺度,
量子化零点是`w_z`.

> 在度后添加`w_z`,这样我们可以
使用FMA操作,但这意味着如果
提供的零点假设它们将在秤子之前减去
应用.

## 应用程序

在 Machete 中的主要优化是预装重量矩阵,以便更接近地匹配子核心布局,以便在加载重量矩陣时更广泛地共享内存负载.这意味着重量矩形必须在调用`machete_gemm`之前预装.流量看起来像:

```python
from vllm import _custom_ops as ops

...
W_q_packed = ops.machete_prepack_B(w_q, wtype)
output = ops.machete_gemm(
    a,
    b_q=W_q_packed,
    b_type=wtype,
    b_scales=w_s,
    b_group_size=group_size
)
```

## 代码生成

由于Machete基于Cutlass,我们可以使用相同的内核模板生成多个类型对和不同的形.我们可以使用`generate.py`生成这个模板的多个实例.

新型对 ( `TypeConfig` 可附加在 `impl_configs` 其他 `generate()` ),这些数据将自动生成 (假设它们可以无需问题支持). `TypeConfig` 您还必须提供 `ImplConfig` 子, `TypeConfig` 包含一个名单 `ScheduleConfig` 其他 `Specialization` ,和默认的. `ScheduleConfig` 它们可以对不同问题形状表现得不同,几乎从来没有一个. `ScheduleConfig` 对于所有问题形状都很好,因此一般来说,产生不同的效果是有益的. `ScheduleConfig` 对于每个问题,每一个问题都需要一个不同的方法. `TypeConfig` 问题形状的不同图表. `ScheduleConfig` 使用者未提供  `schedule` 参数到 `machete_gemm` 现在,我们要去. `Specialization` 定义要产生哪些特征组合,即 `with_zeropoints` 现在 `with_scales` 我们可以通过限制我们生成的组合特性来减少编译时间和最终二进制尺寸.
