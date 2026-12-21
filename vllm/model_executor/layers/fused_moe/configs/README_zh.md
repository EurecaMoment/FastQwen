[English](README)

该目录包含fused_moe内核的不同设置调节配置.
对于不同设置的
- E (专家数量)
- N (中等尺寸)
- device_name 火. 火,火. get_device_name 其他
在 JSON 文件中包含从 M (批量大小) 到所选择的配置的映射.

提供的示例配置为H100上TP2的Mixtral模型
及 A100 混合物具有中间尺寸N=14336,即为TP2我们有
N=7168和TP4我们得到N=3584.

查看`benchmark/kernels/benchmark_moe.py`如何生成这些配置文件.
