[English](README.md)

# 在四个NVIDIAA100 GPU上

`serve-qwen38-bf16-4gpu.sh` 发射本地BF16检查站 A100  GPU  0-3
它保留了全多元模型和原生262,144代币的背景,
专家的TP+平行性,预写缓存和MTP推测解码.
检查点的PLE表被卸载到固定的主机内存中;模型权重
保持BF16.没有使用量化或模型切割.

默认使用每个批量尺寸的三个草图步骤.
将`SPECULATIVE_CONFIG`转换为JSON对象,以测试另一个vLLM投机解码
设计的设计, 项目由目标模型验证. `OMP_NUM_THREADS`
在多进程GPU工作者中降低CPU旋转纠纷的默认设置为1.
默认使用256MB的登录工作空间,并将大输入分量
为了改变这一点,请过关`VLLM_SPARSE_INDEXER_MAX_LOGITS_MB`.
memory/performance 交易. 这不限制每次提示的图像数量.

发射器安装`nvcc-compat.sh`在用户所有的CUDA覆盖下.
验证的CUDA 12.2系统图像,PyTorch/FlashInfer使用CUDA12.9标题,而系统
NVCC是12.2;FlashInfer通过`--compress-mode=size`,而 NVCC12.2没有
包装只删除了这个立方体压缩模式的选项,
样本核和所有数字编译器标志保持不变.
通过 `NVCC_COMPAT=0` 绕过兼容系统工具包的覆盖.

默认设置将绑定到`127.0.0.1:8000`,使用16序列调节器限制,
允许 8,192 批量预填代币, 具有0.97 GPU 内存利用目标,
全文本有足够的KV缓存.
加上. 覆盖`HOST`,`PORT`和`MAX_NUM_SEQS`
在测量不同物体时,`MAX_NUM_BATCHED_TOKENS`或`GPU_MEMORY_UTILIZATION`
提供服务配置.`CPU_OFFLOAD_GB`可选提供每GPU的额外重量
如果启动需要更多的内存,则卸载;这保留了重量值,但可以降低
解码速度.

地方检查点大约为335.28 GiB. PLE 主机的卸载是重要的
在模型加载时,监控主机内存和GPU内存.
在服务运行期间,保持模型路径不变.
